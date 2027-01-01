const { v4: uuidv4 } = require('uuid');
const env = require('../config/env');
const Car = require('../models/Car');
const CarBooking = require('../models/CarBooking');
const Payment = require('../models/Payment');
const Notification = require('../models/Notification');
const AppError = require('../utils/appError');
const { generateBookingCode, calculateCarTotals } = require('../utils/bookingUtils');

async function isCarAvailableForDates(carId, pickupDate, returnDate) {
  const start = new Date(pickupDate);
  const end = new Date(returnDate || pickupDate);
  const conflict = await CarBooking.findOne({
    car: carId,
    status: { $in: ['confirmed', 'pending_payment'] },
    $or: [
      {
        expiresAt: null,
        pickupDate: { $lte: end },
        returnDate: { $gte: start },
      },
      {
        expiresAt: { $gt: new Date() },
        pickupDate: { $lte: end },
        returnDate: { $gte: start },
      },
    ],
  });
  return !conflict;
}

async function createCarBooking({ user, payload }) {
  const {
    carId,
    tripType = 'round_trip',
    pickupLocation,
    destination,
    pickupDate,
    pickupTime,
    returnDate,
    withDriver = true,
    customerDetails,
    paymentMethod = 'cash_counter',
  } = payload;

  const car = await Car.findById(carId);
  if (!car || !car.isAvailable) {
    throw new AppError('Selected car is currently unavailable.', 404, 'CAR_UNAVAILABLE');
  }

  if (withDriver && !car.driverAvailable) {
    throw new AppError('Driver service is not available for this car.', 400, 'DRIVER_UNAVAILABLE');
  }

  if (!withDriver && !car.selfDriveEligible) {
    throw new AppError('This vehicle requires a driver and is not eligible for self-drive.', 400, 'SELF_DRIVE_NOT_ELIGIBLE');
  }

  if (!withDriver && (!customerDetails.cnicNumber || !customerDetails.drivingLicenseNumber)) {
    throw new AppError(
      'CNIC and driving license number are required for self-drive rentals.',
      400,
      'LICENSE_REQUIRED'
    );
  }

  const effectiveReturn = returnDate || pickupDate;
  if (new Date(effectiveReturn) < new Date(pickupDate)) {
    throw new AppError('Return date cannot be earlier than pickup date.', 400, 'INVALID_DATE_RANGE');
  }

  const available = await isCarAvailableForDates(car._id, pickupDate, effectiveReturn);
  if (!available) {
    throw new AppError(
      'This car is already reserved for the selected dates. Please choose another date or vehicle.',
      409,
      'CAR_DATE_CONFLICT'
    );
  }

  const totals = calculateCarTotals({
    pricePerDayPkr: car.pricePerDayPkr,
    driverFeePerDayPkr: car.driverFeePerDayPkr,
    withDriver,
    pickupDate,
    returnDate: effectiveReturn,
  });

  const isCounterPay = paymentMethod === 'cash_counter';
  const bookingStatus = isCounterPay ? 'confirmed' : 'pending_payment';
  const paymentStatus = isCounterPay ? 'pending_counter' : 'awaiting_gateway';
  const expiresAt = isCounterPay ? null : new Date(Date.now() + env.bookingHoldMinutes * 60 * 1000);
  const gatewayMessage = isCounterPay
    ? 'Car reservation confirmed for pay-on-pickup / counter settlement in PKR.'
    : `${paymentMethod.toUpperCase()} gateway checkout is required to finalize payment. Live merchant credentials are not configured in this environment.`;

  const bookingCode = generateBookingCode('CAR');
  const resolvedAdda = car.adda || user.adda || null;
  const resolvedStand = car.stand || user.stand || null;
  const booking = await CarBooking.create({
    adda: resolvedAdda,
    stand: resolvedStand,
    bookingCode,
    user: user._id,
    car: car._id,
    tripType,
    pickupLocation,
    destination,
    pickupDate: new Date(pickupDate),
    pickupTime,
    returnDate: new Date(effectiveReturn),
    withDriver,
    customerDetails,
    currency: 'PKR',
    ...totals,
    status: bookingStatus,
    paymentMethod,
    paymentStatus,
    expiresAt,
    qrPayload: JSON.stringify({
      type: 'CAR',
      code: bookingCode,
      car: `${car.brand} ${car.model}`,
      pickup: pickupLocation,
      destination,
      totalPkr: totals.totalPkr,
    }),
  });

  const payment = await Payment.create({
    adda: resolvedAdda,
    stand: resolvedStand,
    user: user._id,
    bookingModel: 'CarBooking',
    bookingId: booking._id,
    bookingCode,
    method: paymentMethod,
    amountPkr: totals.totalPkr,
    currency: 'PKR',
    status: paymentStatus,
    transactionRef: `PAY-${uuidv4().slice(0, 10).toUpperCase()}`,
    gatewayMessage,
  });

  await Notification.create({
    user: user._id,
    title: isCounterPay
      ? `Car Reservation Confirmed (${bookingCode})`
      : `Car Reservation Pending Payment (${bookingCode})`,
    message: `${car.name} (${withDriver ? 'With Driver' : 'Self-Drive'}) • ${pickupLocation} → ${destination} • PKR ${totals.totalPkr}`,
    category: 'booking',
    metadata: { bookingId: booking._id, bookingCode, type: 'car' },
  });

  const populated = await CarBooking.findById(booking._id).populate('car');
  return { booking: populated, payment };
}

async function cancelCarBooking({ bookingId, userId, isAdmin = false, reason = '' }) {
  const booking = await CarBooking.findById(bookingId).populate('car');
  if (!booking) {
    throw new AppError('Car booking not found.', 404, 'BOOKING_NOT_FOUND');
  }
  if (!isAdmin && String(booking.user) !== String(userId)) {
    throw new AppError('You do not have permission to cancel this booking.', 403, 'FORBIDDEN');
  }
  if (booking.status === 'cancelled') {
    throw new AppError('Booking is already cancelled.', 400, 'ALREADY_CANCELLED');
  }
  if (booking.status === 'completed') {
    throw new AppError('Completed rentals cannot be cancelled.', 400, 'CANNOT_CANCEL_COMPLETED');
  }

  booking.status = 'cancelled';
  booking.cancellationReason = reason || 'Cancelled by customer';
  booking.cancelledAt = new Date();
  if (booking.paymentStatus === 'paid') {
    booking.refundAmountPkr = booking.totalPkr;
    booking.paymentStatus = 'refund_pending';
  }
  await booking.save();

  await Notification.create({
    user: booking.user,
    title: `Car Booking Cancelled (${booking.bookingCode})`,
    message: `Your reservation for ${booking.car?.name || 'vehicle'} has been cancelled.`,
    category: 'booking',
    metadata: { bookingId: booking._id, bookingCode: booking.bookingCode },
  });

  return booking;
}

module.exports = {
  isCarAvailableForDates,
  createCarBooking,
  cancelCarBooking,
};
