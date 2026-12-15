const BusCompany = require('../models/BusCompany');
const Bus = require('../models/Bus');
const BusRoute = require('../models/BusRoute');
const BusSchedule = require('../models/BusSchedule');
const BusSeat = require('../models/BusSeat');
const Car = require('../models/Car');
const BusBooking = require('../models/BusBooking');
const CarBooking = require('../models/CarBooking');
const Payment = require('../models/Payment');
const User = require('../models/User');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');
const { ensureSeatsForSchedule } = require('../services/seatGeneratorService');

const getStats = asyncHandler(async (_req, res) => {
  const [
    totalCustomers,
    totalBuses,
    totalCars,
    totalBusBookings,
    totalCarBookings,
    paidRevenueAgg,
  ] = await Promise.all([
    User.countDocuments({ role: 'customer', isActive: true }),
    Bus.countDocuments({ isActive: true }),
    Car.countDocuments(),
    BusBooking.countDocuments(),
    CarBooking.countDocuments(),
    Payment.aggregate([
      { $match: { status: 'paid' } },
      { $group: { _id: null, total: { $sum: '$amountPkr' } } },
    ]),
  ]);

  res.json({
    success: true,
    data: {
      totalCustomers,
      totalBuses,
      totalCars,
      totalBusBookings,
      totalCarBookings,
      totalPaidRevenuePkr: paidRevenueAgg[0]?.total || 0,
    },
  });
});

const createCompany = asyncHandler(async (req, res) => {
  const company = await BusCompany.create(req.body);
  res.status(201).json({ success: true, data: { company } });
});

const updateCompany = asyncHandler(async (req, res) => {
  const company = await BusCompany.findByIdAndUpdate(req.params.id, req.body, {
    new: true,
    runValidators: true,
  });
  if (!company) throw new AppError('Bus company not found.', 404, 'NOT_FOUND');
  res.json({ success: true, data: { company } });
});

const createBus = asyncHandler(async (req, res) => {
  const payload = { ...req.body };
  if (req.files && req.files.length > 0) {
    payload.images = req.files.map((f) => `/uploads/${f.filename}`);
    payload.primaryImage = payload.images[0];
  }
  const bus = await Bus.create(payload);
  res.status(201).json({ success: true, data: { bus } });
});

const updateBus = asyncHandler(async (req, res) => {
  const bus = await Bus.findByIdAndUpdate(req.params.id, req.body, {
    new: true,
    runValidators: true,
  });
  if (!bus) throw new AppError('Bus not found.', 404, 'NOT_FOUND');
  res.json({ success: true, data: { bus } });
});

const createRoute = asyncHandler(async (req, res) => {
  const route = await BusRoute.create(req.body);
  res.status(201).json({ success: true, data: { route } });
});

const createSchedule = asyncHandler(async (req, res) => {
  const bus = await Bus.findById(req.body.bus);
  if (!bus) throw new AppError('Bus not found.', 404, 'BUS_NOT_FOUND');
  const schedule = await BusSchedule.create(req.body);
  const generatedSeats = await ensureSeatsForSchedule(schedule, bus);
  res.status(201).json({ success: true, data: { schedule, generatedSeats } });
});

const updateSeatStatus = asyncHandler(async (req, res) => {
  const seat = await BusSeat.findByIdAndUpdate(
    req.params.seatId,
    { $set: { status: req.body.status, pricePkr: req.body.pricePkr } },
    { new: true, runValidators: true }
  );
  if (!seat) throw new AppError('Seat not found.', 404, 'SEAT_NOT_FOUND');
  res.json({ success: true, data: { seat } });
});

const createCar = asyncHandler(async (req, res) => {
  const payload = { ...req.body };
  if (req.files && req.files.length > 0) {
    payload.images = req.files.map((f) => `/uploads/${f.filename}`);
    payload.primaryImage = payload.images[0];
  }
  const car = await Car.create(payload);
  res.status(201).json({ success: true, data: { car } });
});

const updateCar = asyncHandler(async (req, res) => {
  const car = await Car.findByIdAndUpdate(req.params.id, req.body, {
    new: true,
    runValidators: true,
  });
  if (!car) throw new AppError('Car not found.', 404, 'CAR_NOT_FOUND');
  res.json({ success: true, data: { car } });
});

const listAllBookings = asyncHandler(async (_req, res) => {
  const [busBookings, carBookings] = await Promise.all([
    BusBooking.find().populate('user', 'fullName email phone').populate('schedule').sort({ createdAt: -1 }).limit(100),
    CarBooking.find().populate('user', 'fullName email phone').populate('car').sort({ createdAt: -1 }).limit(100),
  ]);
  res.json({ success: true, data: { busBookings, carBookings } });
});

const listCustomers = asyncHandler(async (_req, res) => {
  const customers = await User.find({ role: 'customer' }).sort({ createdAt: -1 }).limit(100);
  res.json({ success: true, data: { customers } });
});

const listPayments = asyncHandler(async (_req, res) => {
  const payments = await Payment.find().populate('user', 'fullName email').sort({ createdAt: -1 }).limit(100);
  res.json({ success: true, data: { payments } });
});

const markPaymentSettled = asyncHandler(async (req, res) => {
  const payment = await Payment.findById(req.params.id);
  if (!payment) throw new AppError('Payment record not found.', 404, 'PAYMENT_NOT_FOUND');
  payment.status = 'paid';
  payment.gatewayMessage = 'Settled and verified by admin.';
  await payment.save();

  if (payment.bookingModel === 'BusBooking') {
    await BusBooking.findByIdAndUpdate(payment.bookingId, {
      $set: { paymentStatus: 'paid', status: 'confirmed', expiresAt: null },
    });
  } else {
    await CarBooking.findByIdAndUpdate(payment.bookingId, {
      $set: { paymentStatus: 'paid', status: 'confirmed', expiresAt: null },
    });
  }

  res.json({ success: true, data: { payment } });
});

module.exports = {
  getStats,
  createCompany,
  updateCompany,
  createBus,
  updateBus,
  createRoute,
  createSchedule,
  updateSeatStatus,
  createCar,
  updateCar,
  listAllBookings,
  listCustomers,
  listPayments,
  markPaymentSettled,
};
