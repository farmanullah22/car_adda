const BusBooking = require('../models/BusBooking');
const CarBooking = require('../models/CarBooking');
const Payment = require('../models/Payment');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');
const { createBusBooking, cancelBusBooking, populateBusBooking } = require('../services/busBookingService');
const { createCarBooking, cancelCarBooking } = require('../services/carBookingService');
const { releaseExpiredReservations } = require('../services/bookingCleanupService');
const { recordActivity } = require('../utils/activityHelper');

const createBusBookingHandler = asyncHandler(async (req, res) => {
  const result = await createBusBooking({ user: req.user, payload: req.body });
  await recordActivity({
    actor: req.user,
    action: 'BOOKING_CREATED',
    addaId: result.booking?.adda,
    standId: result.booking?.stand,
    targetModel: 'BusBooking',
    targetId: result.booking?._id,
    summary: `Bus ticket ${result.booking?.bookingCode} created (${result.booking?.seatNumbers?.join(', ')})`,
    metadata: { bookingCode: result.booking?.bookingCode, totalPkr: result.booking?.totalPkr },
    realtimeEvent: 'booking:updated',
    realtimePayload: { type: 'bus', bookingId: result.booking?._id, bookingCode: result.booking?.bookingCode },
  });
  res.status(201).json({
    success: true,
    data: result,
  });
});

const getAllBookings = asyncHandler(async (req, res) => {
  await releaseExpiredReservations();
  const { tab } = req.query; // upcoming | completed | cancelled

  let statusFilter = {};
  if (tab === 'upcoming') {
    statusFilter = { status: { $in: ['confirmed', 'pending_payment'] } };
  } else if (tab === 'completed') {
    statusFilter = { status: 'completed' };
  } else if (tab === 'cancelled') {
    statusFilter = { status: { $in: ['cancelled', 'expired'] } };
  }

  let ownerFilter = { user: req.user._id };
  if (req.user.role === 'super_admin' || (req.user.role === 'admin' && !req.user.adda)) {
    ownerFilter = {};
  } else if (['manager', 'monshi', 'admin'].includes(req.user.role) && req.user.adda) {
    ownerFilter = { adda: req.user.adda._id || req.user.adda };
    if (req.user.role === 'monshi' && req.user.stand) {
      ownerFilter.stand = req.user.stand._id || req.user.stand;
    }
  }

  const [busBookings, carBookings] = await Promise.all([
    BusBooking.find({ ...ownerFilter, ...statusFilter })
      .populate({
        path: 'schedule',
        populate: [
          { path: 'bus', populate: { path: 'company' } },
          { path: 'route' },
        ],
      })
      .sort({ createdAt: -1 }),
    CarBooking.find({ ...ownerFilter, ...statusFilter })
      .populate('car')
      .sort({ createdAt: -1 }),
  ]);

  res.json({
    success: true,
    data: {
      busBookings,
      carBookings,
    },
  });
});

const getBusBookingById = asyncHandler(async (req, res) => {
  const { booking } = await populateBusBooking(req.params.id);
  if (!booking) {
    throw new AppError('Bus booking not found.', 404, 'BOOKING_NOT_FOUND');
  }
  const isManagement = ['admin', 'manager', 'monshi'].includes(req.user.role);
  if (!isManagement && String(booking.user) !== String(req.user._id)) {
    throw new AppError('Access denied.', 403, 'FORBIDDEN');
  }
  const payment = await Payment.findOne({ bookingModel: 'BusBooking', bookingId: booking._id });
  res.json({
    success: true,
    data: { booking, payment },
  });
});

const cancelBusBookingHandler = asyncHandler(async (req, res) => {
  const result = await cancelBusBooking({
    bookingId: req.params.id,
    userId: req.user._id,
    isAdmin: ['admin', 'manager', 'monshi'].includes(req.user.role),
    reason: req.body?.reason,
  });
  res.json({
    success: true,
    data: result,
  });
});

const createCarBookingHandler = asyncHandler(async (req, res) => {
  const result = await createCarBooking({ user: req.user, payload: req.body });
  await recordActivity({
    actor: req.user,
    action: 'CAR_BOOKING_CREATED',
    addaId: result.booking?.adda,
    standId: result.booking?.stand,
    targetModel: 'CarBooking',
    targetId: result.booking?._id,
    summary: `Car booking ${result.booking?.bookingCode} created`,
    metadata: { bookingCode: result.booking?.bookingCode, totalPkr: result.booking?.totalPkr },
    realtimeEvent: 'booking:updated',
    realtimePayload: { type: 'car', bookingId: result.booking?._id, bookingCode: result.booking?.bookingCode },
  });
  res.status(201).json({
    success: true,
    data: result,
  });
});

const getUserCarBookings = asyncHandler(async (req, res) => {
  const carBookings = await CarBooking.find({ user: req.user._id })
    .populate('car')
    .sort({ createdAt: -1 });
  res.json({
    success: true,
    data: { carBookings },
  });
});

const getCarBookingById = asyncHandler(async (req, res) => {
  const booking = await CarBooking.findById(req.params.id).populate('car');
  if (!booking) {
    throw new AppError('Car booking not found.', 404, 'BOOKING_NOT_FOUND');
  }
  if (!['admin', 'manager', 'monshi'].includes(req.user.role) && String(booking.user) !== String(req.user._id)) {
    throw new AppError('Access denied.', 403, 'FORBIDDEN');
  }
  const payment = await Payment.findOne({ bookingModel: 'CarBooking', bookingId: booking._id });
  res.json({
    success: true,
    data: { booking, payment },
  });
});

const cancelCarBookingHandler = asyncHandler(async (req, res) => {
  const booking = await cancelCarBooking({
    bookingId: req.params.id,
    userId: req.user._id,
    isAdmin: ['admin', 'manager', 'monshi'].includes(req.user.role),
    reason: req.body?.reason,
  });
  res.json({
    success: true,
    data: { booking },
  });
});

module.exports = {
  createBusBookingHandler,
  getAllBookings,
  getBusBookingById,
  cancelBusBookingHandler,
  createCarBookingHandler,
  getUserCarBookings,
  getCarBookingById,
  cancelCarBookingHandler,
};
