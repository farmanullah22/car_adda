const mongoose = require('mongoose');
const { v4: uuidv4 } = require('uuid');
const env = require('../config/env');
const { isTransactionSupported } = require('../config/db');
const BusSchedule = require('../models/BusSchedule');
const BusSeat = require('../models/BusSeat');
const BusBooking = require('../models/BusBooking');
const Payment = require('../models/Payment');
const Notification = require('../models/Notification');
const AppError = require('../utils/appError');
const { generateBookingCode, calculateBusTotals } = require('../utils/bookingUtils');
const { releaseExpiredReservations } = require('./bookingCleanupService');

function resolvePaymentOutcome(paymentMethod) {
  if (paymentMethod === 'cash_counter') {
    return {
      bookingStatus: 'confirmed',
      paymentStatus: 'pending_counter',
      seatStatus: 'booked',
      gatewayMessage:
        'Counter payment reservation confirmed. Please pay in PKR at the terminal counter at least 45 minutes before departure.',
      expiresAt: null,
    };
  }

  return {
    bookingStatus: 'pending_payment',
    paymentStatus: 'awaiting_gateway',
    seatStatus: 'held',
    gatewayMessage:
      `${paymentMethod.toUpperCase()} payment gateway checkout is required to complete this payment. Live merchant credentials are not configured in this environment, so seats are temporarily held.`,
    expiresAt: new Date(Date.now() + env.bookingHoldMinutes * 60 * 1000),
  };
}

async function lockSeatsAtomically({ scheduleId, seatIds, seatStatus, heldUntil, session }) {
  const uniqueIds = [...new Set(seatIds.map(String))];
  const updateResult = await BusSeat.updateMany(
    {
      _id: { $in: uniqueIds },
      schedule: scheduleId,
      status: 'available',
    },
    {
      $set: {
        status: seatStatus,
        heldUntil: heldUntil || null,
      },
    },
    session ? { session } : {}
  );

  if (updateResult.modifiedCount !== uniqueIds.length) {
    throw new AppError(
      'One or more selected seats have just been booked by another passenger. Please select different seats.',
      409,
      'SEAT_ALREADY_BOOKED'
    );
  }

  return BusSeat.find({ _id: { $in: uniqueIds }, schedule: scheduleId }, null, session ? { session } : {});
}

async function createBusBooking({ user, payload }) {
  const {
    scheduleId,
    returnScheduleId,
    seatIds,
    returnSeatIds = [],
    passengers,
    contactName,
    contactPhone,
    contactEmail,
    boardingPoint,
    droppingPoint,
    paymentMethod = 'cash_counter',
  } = payload;

  await releaseExpiredReservations(scheduleId);
  if (returnScheduleId) {
    await releaseExpiredReservations(returnScheduleId);
  }

  const schedule = await BusSchedule.findById(scheduleId).populate({
    path: 'bus',
    populate: { path: 'company' },
  }).populate('route');

  if (!schedule || schedule.status === 'cancelled' || schedule.status === 'completed') {
    throw new AppError('Selected bus schedule is no longer available for booking.', 400, 'SCHEDULE_UNAVAILABLE');
  }

  let returnSchedule = null;
  if (returnScheduleId) {
    returnSchedule = await BusSchedule.findById(returnScheduleId).populate('route');
    if (!returnSchedule || returnSchedule.status === 'cancelled') {
      throw new AppError('Selected return schedule is unavailable.', 400, 'RETURN_SCHEDULE_UNAVAILABLE');
    }
    if (!Array.isArray(returnSeatIds) || returnSeatIds.length === 0) {
      throw new AppError('Please select seats for your return journey.', 400, 'RETURN_SEATS_REQUIRED');
    }
  }

  const outcome = resolvePaymentOutcome(paymentMethod);
  const executeBooking = async (session = null) => {
    const lockedOutbound = await lockSeatsAtomically({
      scheduleId,
      seatIds,
      seatStatus: outcome.seatStatus,
      heldUntil: outcome.expiresAt,
      session,
    });

    let lockedReturn = [];
    if (returnScheduleId && returnSeatIds.length > 0) {
      lockedReturn = await lockSeatsAtomically({
        scheduleId: returnScheduleId,
        seatIds: returnSeatIds,
        seatStatus: outcome.seatStatus,
        heldUntil: outcome.expiresAt,
        session,
      });
    }

    const totals = calculateBusTotals({
      seats: lockedOutbound,
      returnSeats: lockedReturn,
      taxRate: schedule.taxRate,
      serviceChargePkr: schedule.serviceChargePkr,
    });

    const mappedPassengers = passengers.map((p, idx) => ({
      name: p.name,
      age: Number(p.age),
      gender: p.gender,
      seatNumber: p.seatNumber || lockedOutbound[idx]?.seatNumber || lockedOutbound[0].seatNumber,
      contactPhone: p.contactPhone || contactPhone,
      email: p.email || contactEmail,
    }));

    const bookingCode = generateBookingCode('BUS');
    const resolvedAdda = schedule.adda || user.adda || null;
    const resolvedStand = schedule.stand || user.stand || null;
    const bookingDoc = new BusBooking({
      adda: resolvedAdda,
      stand: resolvedStand,
      bookingCode,
      user: user._id,
      schedule: schedule._id,
      returnSchedule: returnSchedule ? returnSchedule._id : null,
      tripType: returnSchedule ? 'round_trip' : 'one_way',
      seatIds: lockedOutbound.map((s) => s._id),
      seatNumbers: lockedOutbound.map((s) => s.seatNumber),
      returnSeatIds: lockedReturn.map((s) => s._id),
      returnSeatNumbers: lockedReturn.map((s) => s.seatNumber),
      passengers: mappedPassengers,
      contactName,
      contactPhone,
      contactEmail,
      boardingPoint: boardingPoint || schedule.route.originTerminal,
      droppingPoint: droppingPoint || schedule.route.destinationTerminal,
      currency: 'PKR',
      ...totals,
      status: outcome.bookingStatus,
      paymentMethod,
      paymentStatus: outcome.paymentStatus,
      expiresAt: outcome.expiresAt,
      qrPayload: JSON.stringify({
        type: 'BUS',
        code: bookingCode,
        route: `${schedule.route.originCity}-${schedule.route.destinationCity}`,
        seats: lockedOutbound.map((s) => s.seatNumber),
        totalPkr: totals.totalPkr,
      }),
    });

    await bookingDoc.save(session ? { session } : {});

    const allLockedSeatIds = [...lockedOutbound, ...lockedReturn].map((s) => s._id);
    await BusSeat.updateMany(
      { _id: { $in: allLockedSeatIds } },
      { $set: { bookedByBooking: bookingDoc._id } },
      session ? { session } : {}
    );

    const payment = new Payment({
      adda: resolvedAdda,
      stand: resolvedStand,
      user: user._id,
      bookingModel: 'BusBooking',
      bookingId: bookingDoc._id,
      bookingCode,
      method: paymentMethod,
      amountPkr: totals.totalPkr,
      currency: 'PKR',
      status: outcome.paymentStatus,
      transactionRef: `PAY-${uuidv4().slice(0, 10).toUpperCase()}`,
      gatewayMessage: outcome.gatewayMessage,
    });
    await payment.save(session ? { session } : {});

    await Notification.create(
      [
        {
          user: user._id,
          title:
            outcome.bookingStatus === 'confirmed'
              ? `Bus Booking Confirmed (${bookingCode})`
              : `Seat Hold Created (${bookingCode})`,
          message:
            outcome.bookingStatus === 'confirmed'
              ? `${schedule.route.originCity} to ${schedule.route.destinationCity} • Seats ${bookingDoc.seatNumbers.join(', ')} • PKR ${totals.totalPkr}`
              : `${outcome.gatewayMessage} Reference: ${bookingCode}`,
          category: 'booking',
          metadata: { bookingId: bookingDoc._id, bookingCode, type: 'bus' },
        },
      ],
      session ? { session } : {}
    );

    return { booking: bookingDoc, payment };
  };

  if (isTransactionSupported()) {
    const session = await mongoose.startSession();
    try {
      let result;
      await session.withTransaction(async () => {
        result = await executeBooking(session);
      });
      return populateBusBooking(result.booking._id, result.payment);
    } finally {
      await session.endSession();
    }
  }

  // Standalone MongoDB fallback: atomic conditional updateMany + rollback on failure
  const uniqueOutboundIds = [...new Set(seatIds.map(String))];
  const uniqueReturnIds = [...new Set(returnSeatIds.map(String))];
  try {
    const result = await executeBooking(null);
    return populateBusBooking(result.booking._id, result.payment);
  } catch (err) {
    await BusSeat.updateMany(
      { _id: { $in: [...uniqueOutboundIds, ...uniqueReturnIds] }, bookedByBooking: null },
      { $set: { status: 'available', heldUntil: null } }
    );
    throw err;
  }
}

async function populateBusBooking(bookingId, payment = null) {
  const booking = await BusBooking.findById(bookingId)
    .populate({
      path: 'schedule',
      populate: [
        { path: 'bus', populate: { path: 'company' } },
        { path: 'route' },
      ],
    })
    .populate({
      path: 'returnSchedule',
      populate: [
        { path: 'bus', populate: { path: 'company' } },
        { path: 'route' },
      ],
    });

  return { booking, payment };
}

async function cancelBusBooking({ bookingId, userId, isAdmin = false, reason = '' }) {
  const booking = await BusBooking.findById(bookingId).populate('schedule');
  if (!booking) {
    throw new AppError('Bus booking not found.', 404, 'BOOKING_NOT_FOUND');
  }
  if (!isAdmin && String(booking.user) !== String(userId)) {
    throw new AppError('You do not have permission to cancel this booking.', 403, 'FORBIDDEN');
  }
  if (booking.status === 'cancelled') {
    throw new AppError('Booking is already cancelled.', 400, 'ALREADY_CANCELLED');
  }
  if (booking.status === 'completed') {
    throw new AppError('Completed trips cannot be cancelled.', 400, 'CANNOT_CANCEL_COMPLETED');
  }

  const hoursUntilDeparture =
    (new Date(booking.schedule.departureTime).getTime() - Date.now()) / (1000 * 60 * 60);

  let refundRatio = 0;
  if (hoursUntilDeparture >= 12) {
    refundRatio = 1;
  } else if (hoursUntilDeparture >= 4) {
    refundRatio = 0.5;
  }

  const paidAmount = booking.paymentStatus === 'paid' ? booking.totalPkr : 0;
  const refundAmountPkr = Math.round(paidAmount * refundRatio);

  booking.status = 'cancelled';
  booking.cancellationReason = reason || 'Cancelled by customer';
  booking.cancelledAt = new Date();
  booking.refundAmountPkr = refundAmountPkr;
  if (booking.paymentStatus === 'paid') {
    booking.paymentStatus = refundAmountPkr > 0 ? 'refund_pending' : 'paid';
  }
  await booking.save();

  const allSeats = [...(booking.seatIds || []), ...(booking.returnSeatIds || [])];
  if (allSeats.length > 0) {
    await BusSeat.updateMany(
      { _id: { $in: allSeats } },
      { $set: { status: 'available', heldUntil: null, bookedByBooking: null } }
    );
  }

  await Notification.create({
    user: booking.user,
    title: `Booking Cancelled (${booking.bookingCode})`,
    message:
      refundAmountPkr > 0
        ? `Your booking has been cancelled. Eligible refund: PKR ${refundAmountPkr}.`
        : 'Your booking has been cancelled and seats released.',
    category: 'booking',
    metadata: { bookingId: booking._id, bookingCode: booking.bookingCode },
  });

  return populateBusBooking(booking._id);
}

module.exports = {
  createBusBooking,
  cancelBusBooking,
  populateBusBooking,
};
