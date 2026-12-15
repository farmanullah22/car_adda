const BusBooking = require('../models/BusBooking');
const BusSeat = require('../models/BusSeat');

async function releaseExpiredReservations(scheduleId = null) {
  const now = new Date();
  const bookingQuery = {
    status: 'pending_payment',
    expiresAt: { $ne: null, $lt: now },
  };
  if (scheduleId) {
    bookingQuery.schedule = scheduleId;
  }

  const expiredBookings = await BusBooking.find(bookingQuery).select('_id seatIds returnSeatIds');
  if (expiredBookings.length > 0) {
    const bookingIds = expiredBookings.map((b) => b._id);
    const seatIds = expiredBookings.flatMap((b) => [...(b.seatIds || []), ...(b.returnSeatIds || [])]);

    await BusBooking.updateMany(
      { _id: { $in: bookingIds }, status: 'pending_payment' },
      { $set: { status: 'expired' } }
    );

    if (seatIds.length > 0) {
      await BusSeat.updateMany(
        { _id: { $in: seatIds }, bookedByBooking: { $in: bookingIds } },
        { $set: { status: 'available', heldUntil: null, bookedByBooking: null } }
      );
    }
  }

  const seatCleanupQuery = {
    status: 'held',
    heldUntil: { $ne: null, $lt: now },
  };
  if (scheduleId) {
    seatCleanupQuery.schedule = scheduleId;
  }
  await BusSeat.updateMany(seatCleanupQuery, {
    $set: { status: 'available', heldUntil: null, bookedByBooking: null },
  });
}

module.exports = {
  releaseExpiredReservations,
};
