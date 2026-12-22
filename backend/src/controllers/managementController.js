const User = require('../models/User');
const BusCompany = require('../models/BusCompany');
const Bus = require('../models/Bus');
const BusRoute = require('../models/BusRoute');
const BusSchedule = require('../models/BusSchedule');
const BusSeat = require('../models/BusSeat');
const Car = require('../models/Car');
const BusBooking = require('../models/BusBooking');
const CarBooking = require('../models/CarBooking');
const Payment = require('../models/Payment');
const TripExpense = require('../models/TripExpense');
const DailyClosing = require('../models/DailyClosing');
const TripSettlement = require('../models/TripSettlement');
const AppError = require('../utils/appError');

function getDateBounds(dateFilter, explicitDate) {
  if (explicitDate) {
    const start = new Date(`${explicitDate}T00:00:00.000Z`);
    if (!Number.isNaN(start.getTime())) {
      const end = new Date(start.getTime() + 24 * 60 * 60 * 1000 - 1);
      return { $gte: start, $lte: end };
    }
  }
  if (dateFilter === 'today') {
    const now = new Date();
    const start = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate(), 0, 0, 0));
    const end = new Date(start.getTime() + 24 * 60 * 60 * 1000 - 1);
    return { $gte: start, $lte: end };
  }
  if (dateFilter === 'week') {
    const now = new Date();
    const start = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() - 1, 0, 0, 0));
    const end = new Date(start.getTime() + 8 * 24 * 60 * 60 * 1000 - 1);
    return { $gte: start, $lte: end };
  }
  return null;
}

function matchesSearch(q, fields) {
  if (!q) return true;
  const needle = String(q).trim().toLowerCase();
  if (!needle) return true;
  return fields.some((f) => String(f || '').toLowerCase().includes(needle));
}
const asyncHandler = require('../utils/asyncHandler');
const { ensureSeatsForSchedule } = require('../services/seatGeneratorService');

async function enrichSchedulesWithSeats(schedules) {
  const scheduleIds = schedules.map((s) => s._id);
  const counts = await BusSeat.aggregate([
    { $match: { schedule: { $in: scheduleIds } } },
    {
      $group: {
        _id: '$schedule',
        totalSeats: { $sum: 1 },
        availableSeats: {
          $sum: { $cond: [{ $eq: ['$status', 'available'] }, 1, 0] },
        },
        bookedSeats: {
          $sum: { $cond: [{ $ne: ['$status', 'available'] }, 1, 0] },
        },
      },
    },
  ]);

  const countMap = new Map(counts.map((c) => [String(c._id), c]));
  return schedules.map((s) => {
    const obj = s.toObject ? s.toObject() : s;
    const summary = countMap.get(String(s._id)) || {
      totalSeats: obj.bus?.totalSeats || 0,
      availableSeats: obj.bus?.totalSeats || 0,
      bookedSeats: 0,
    };
    return {
      ...obj,
      totalSeats: summary.totalSeats,
      availableSeats: summary.availableSeats,
      bookedSeats: summary.bookedSeats,
    };
  });
}

const getDashboard = asyncHandler(async (_req, res) => {
  const [
    staffUsers,
    activeBuses,
    activeCars,
    activeRoutes,
    schedules,
    busBookings,
    carBookings,
    expenses,
  ] = await Promise.all([
    User.find({ role: { $in: ['manager', 'driver', 'monshi'] } }).sort({ createdAt: -1 }),
    Bus.countDocuments({ isActive: true }),
    Car.countDocuments({ isAvailable: true }),
    BusRoute.countDocuments({ isActive: true }),
    BusSchedule.find()
      .populate({ path: 'bus', populate: { path: 'company' } })
      .populate('route')
      .populate('driver', 'fullName phone licenseNumber')
      .sort({ departureTime: 1 })
      .limit(20),
    BusBooking.find({ status: { $ne: 'cancelled' } })
      .populate({
        path: 'schedule',
        populate: [{ path: 'bus' }, { path: 'route' }],
      })
      .sort({ createdAt: -1 })
      .limit(30),
    CarBooking.find({ status: { $ne: 'cancelled' } })
      .populate('car')
      .sort({ createdAt: -1 })
      .limit(20),
    TripExpense.find()
      .populate('driver', 'fullName phone')
      .populate({ path: 'schedule', populate: [{ path: 'route' }, { path: 'bus' }] })
      .sort({ createdAt: -1 })
      .limit(30),
  ]);

  const totalBusRevenuePkr = busBookings
    .filter((b) => b.paymentStatus === 'paid' || b.status === 'confirmed')
    .reduce((sum, b) => sum + (b.totalPkr || 0), 0);
  const totalCarRevenuePkr = carBookings
    .filter((b) => b.paymentStatus === 'paid' || b.status === 'confirmed')
    .reduce((sum, b) => sum + (b.totalPkr || 0), 0);
  const totalCommissionPkr = schedules.reduce((sum, s) => sum + (s.addaCommissionPkr || 0), 0);
  const totalExpensesPkr = expenses
    .filter((e) => e.status !== 'rejected')
    .reduce((sum, e) => sum + (e.amountPkr || 0), 0);
  const totalRevenuePkr = totalBusRevenuePkr + totalCarRevenuePkr;

  const staffCounts = {
    manager: staffUsers.filter((u) => u.role === 'manager' && u.isActive).length,
    monshi: staffUsers.filter((u) => u.role === 'monshi' && u.isActive).length,
    driver: staffUsers.filter((u) => u.role === 'driver' && u.isActive).length,
  };

  res.json({
    success: true,
    data: {
      summary: {
        totalRevenuePkr,
        totalBusRevenuePkr,
        totalCarRevenuePkr,
        totalCommissionPkr,
        totalExpensesPkr,
        netRevenuePkr: totalRevenuePkr - totalExpensesPkr,
        activeBuses,
        activeCars,
        activeRoutes,
        totalSchedules: schedules.length,
        totalBookings: busBookings.length + carBookings.length,
        pendingExpensesCount: expenses.filter((e) => e.status === 'pending').length,
        staffCounts,
      },
      schedules: await enrichSchedulesWithSeats(schedules.slice(0, 10)),
      recentBusBookings: busBookings.slice(0, 10),
      recentExpenses: expenses.slice(0, 10),
    },
  });
});

const listStaff = asyncHandler(async (_req, res) => {
  const staff = await User.find({ role: { $in: ['manager', 'driver', 'monshi'] } }).sort({
    role: 1,
    createdAt: -1,
  });
  res.json({ success: true, data: { staff } });
});

const createStaff = asyncHandler(async (req, res) => {
  const { fullName, email, phone, password, role, city, licenseNumber, assignedVehicle } = req.body;
  if (!['manager', 'driver', 'monshi'].includes(role)) {
    throw new AppError('Role must be manager, driver, or monshi.', 400, 'INVALID_ROLE');
  }
  if (!fullName || !email || !phone || !password || password.length < 6) {
    throw new AppError('Name, email, phone, and password (min 6 chars) are required.', 400, 'VALIDATION_ERROR');
  }

  const existing = await User.findOne({
    $or: [{ email: String(email).toLowerCase().trim() }, { phone: String(phone).trim() }],
  });
  if (existing) {
    throw new AppError('A staff member with this email or phone already exists.', 409, 'USER_EXISTS');
  }

  const passwordHash = await User.hashPassword(password);
  const user = await User.create({
    fullName: String(fullName).trim(),
    email: String(email).toLowerCase().trim(),
    phone: String(phone).trim(),
    passwordHash,
    role,
    city: city || 'Mardan',
    licenseNumber: licenseNumber || '',
    assignedVehicle: assignedVehicle || '',
  });

  res.status(201).json({ success: true, data: { user } });
});

const toggleStaffActive = asyncHandler(async (req, res) => {
  const user = await User.findById(req.params.id);
  if (!user) throw new AppError('Staff user not found.', 404, 'USER_NOT_FOUND');
  if (String(user._id) === String(req.user._id)) {
    throw new AppError('You cannot deactivate your own active account.', 400, 'SELF_DEACTIVATE');
  }
  user.isActive = !user.isActive;
  await user.save();
  res.json({ success: true, data: { user } });
});

const listSchedules = asyncHandler(async (req, res) => {
  const filter = {};
  if (req.query.status && req.query.status !== 'all') filter.status = req.query.status;
  const bounds = getDateBounds(req.query.dateFilter, req.query.date);
  if (bounds) filter.departureTime = bounds;

  const schedules = await BusSchedule.find(filter)
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route')
    .populate('driver', 'fullName phone licenseNumber')
    .populate('monshi', 'fullName phone')
    .sort({ queueNumber: 1, departureTime: 1 })
    .limit(100);

  const search = req.query.search;
  const filtered = schedules.filter((s) =>
    matchesSearch(search, [
      s.queueNumber,
      s.bus?.name,
      s.bus?.registrationNumber,
      s.route?.originCity,
      s.route?.destinationCity,
      s.driver?.fullName,
    ])
  );

  const enriched = await enrichSchedulesWithSeats(filtered);
  res.json({ success: true, data: { schedules: enriched } });
});

const createSchedule = asyncHandler(async (req, res) => {
  const {
    busId,
    routeId,
    driverId,
    departureTime,
    arrivalTime,
    basePricePkr,
    addaCommissionPkr,
    queueNumber,
    notes,
  } = req.body;

  const [bus, route] = await Promise.all([Bus.findById(busId), BusRoute.findById(routeId)]);
  if (!bus) throw new AppError('Bus not found.', 404, 'BUS_NOT_FOUND');
  if (!route) throw new AppError('Route not found.', 404, 'ROUTE_NOT_FOUND');

  const dep = departureTime ? new Date(departureTime) : new Date(Date.now() + 2 * 3600 * 1000);
  const arr = arrivalTime
    ? new Date(arrivalTime)
    : new Date(dep.getTime() + (route.estimatedDurationMinutes || 120) * 60 * 1000);

  const maxQueueDoc = await BusSchedule.findOne().sort({ queueNumber: -1 }).select('queueNumber');
  const nextQueue = queueNumber || (maxQueueDoc?.queueNumber || 0) + 1;

  const schedule = await BusSchedule.create({
    bus: bus._id,
    route: route._id,
    driver: driverId || null,
    monshi: req.user.role === 'monshi' ? req.user._id : null,
    queueNumber: nextQueue,
    addaCommissionPkr: addaCommissionPkr ?? 300,
    notes: notes || '',
    departureTime: dep,
    arrivalTime: arr,
    basePricePkr: Number(basePricePkr) || 800,
    boardingPoints: [{ name: route.originTerminal, timeLabel: dep.toISOString().slice(11, 16) }],
    droppingPoints: [{ name: route.destinationTerminal, timeLabel: arr.toISOString().slice(11, 16) }],
  });

  await ensureSeatsForSchedule(schedule, bus);

  const populated = await BusSchedule.findById(schedule._id)
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route')
    .populate('driver', 'fullName phone licenseNumber');

  res.status(201).json({ success: true, data: { schedule: populated } });
});

const updateScheduleStatus = asyncHandler(async (req, res) => {
  const { status, queueNumber } = req.body;
  const schedule = await BusSchedule.findById(req.params.id);
  if (!schedule) throw new AppError('Schedule not found.', 404, 'SCHEDULE_NOT_FOUND');

  if (
    req.user.role === 'driver' &&
    schedule.driver &&
    String(schedule.driver) !== String(req.user._id)
  ) {
    throw new AppError('Drivers can only update their assigned trips.', 403, 'FORBIDDEN');
  }

  if (status) {
    if (!['scheduled', 'boarding', 'departed', 'completed', 'cancelled'].includes(status)) {
      throw new AppError('Invalid schedule status.', 400, 'INVALID_STATUS');
    }
    schedule.status = status;
  }
  if (queueNumber !== undefined && ['manager', 'monshi', 'admin'].includes(req.user.role)) {
    schedule.queueNumber = Number(queueNumber);
  }
  await schedule.save();

  const populated = await BusSchedule.findById(schedule._id)
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route')
    .populate('driver', 'fullName phone licenseNumber');

  res.json({ success: true, data: { schedule: populated } });
});

const listFleetResources = asyncHandler(async (_req, res) => {
  const [buses, routes, cars, companies, drivers] = await Promise.all([
    Bus.find().populate('company').sort({ createdAt: -1 }),
    BusRoute.find().sort({ originCity: 1, destinationCity: 1 }),
    Car.find().sort({ createdAt: -1 }),
    BusCompany.find().sort({ name: 1 }),
    User.find({ role: 'driver', isActive: true }).select('fullName phone licenseNumber assignedVehicle'),
  ]);
  res.json({ success: true, data: { buses, routes, cars, companies, drivers } });
});

const createBus = asyncHandler(async (req, res) => {
  const { name, registrationNumber, busType, totalSeats, companyId, description } = req.body;
  let company = companyId ? await BusCompany.findById(companyId) : await BusCompany.findOne();
  if (!company) {
    company = await BusCompany.create({ name: 'Mardan Adda Express', code: 'MAE', headquartersCity: 'Mardan' });
  }

  const seatsCount = Number(totalSeats) || 30;
  const layoutType = busType === 'Sleeper' ? 'sleeper_2x1' : busType === 'Luxury' ? 'luxury_2x1' : 'standard_2x2';

  const bus = await Bus.create({
    company: company._id,
    name: String(name || 'Mardan Coach').trim(),
    registrationNumber: String(registrationNumber || `MRD-${Date.now().toString().slice(-4)}`).toUpperCase().trim(),
    busType: busType || 'Standard',
    layoutType,
    totalSeats: seatsCount,
    amenities: ['AC', 'Charging'],
    primaryImage: busType === 'Sleeper' ? 'asset:sleeper_bus' : 'asset:standard_bus',
    images: [busType === 'Sleeper' ? 'asset:sleeper_bus' : 'asset:standard_bus'],
    description: description || 'Mardan Adda managed coach',
  });

  const populated = await Bus.findById(bus._id).populate('company');
  res.status(201).json({ success: true, data: { bus: populated } });
});

const createRoute = asyncHandler(async (req, res) => {
  const { originCity, destinationCity, originTerminal, destinationTerminal, distanceKm, estimatedDurationMinutes } = req.body;
  if (!originCity || !destinationCity) {
    throw new AppError('Origin and destination cities are required.', 400, 'VALIDATION_ERROR');
  }
  const route = await BusRoute.create({
    originCity: String(originCity).trim(),
    destinationCity: String(destinationCity).trim(),
    originTerminal: originTerminal || `${originCity} Adda`,
    destinationTerminal: destinationTerminal || `${destinationCity} Terminal`,
    distanceKm: Number(distanceKm) || 65,
    estimatedDurationMinutes: Number(estimatedDurationMinutes) || 90,
  });
  res.status(201).json({ success: true, data: { route } });
});

const createCar = asyncHandler(async (req, res) => {
  const { name, brand, model, year, registrationNumber, category, passengerCapacity, pricePerDayPkr, city } = req.body;
  const car = await Car.create({
    name: name || `${brand || 'Toyota'} ${model || 'Corolla'}`,
    brand: brand || 'Toyota',
    model: model || 'Corolla',
    year: Number(year) || 2024,
    registrationNumber: String(registrationNumber || `MRD-C-${Date.now().toString().slice(-4)}`).toUpperCase().trim(),
    category: category || 'Sedan',
    transmission: 'Automatic',
    fuelType: 'Petrol',
    passengerCapacity: Number(passengerCapacity) || 4,
    pricePerDayPkr: Number(pricePerDayPkr) || 6500,
    city: city || 'Mardan',
    primaryImage: 'asset:sedan_car',
    images: ['asset:sedan_car'],
  });
  res.status(201).json({ success: true, data: { car } });
});

const listBookings = asyncHandler(async (req, res) => {
  const filter = {};
  const bounds = getDateBounds(req.query.dateFilter, req.query.date);
  if (bounds) filter.createdAt = bounds;
  if (req.query.paymentStatus && req.query.paymentStatus !== 'all') {
    filter.paymentStatus = req.query.paymentStatus;
  }

  const [busBookings, carBookings] = await Promise.all([
    BusBooking.find(filter)
      .populate('user', 'fullName role phone')
      .populate({
        path: 'schedule',
        populate: [{ path: 'bus' }, { path: 'route' }, { path: 'driver', select: 'fullName phone' }],
      })
      .sort({ createdAt: -1 })
      .limit(120),
    CarBooking.find(filter)
      .populate('user', 'fullName role phone')
      .populate('car')
      .sort({ createdAt: -1 })
      .limit(60),
  ]);

  const search = req.query.search;
  const filteredBus = busBookings.filter((b) =>
    matchesSearch(search, [
      b.bookingCode,
      b.contactName,
      b.contactPhone,
      b.schedule?.route?.originCity,
      b.schedule?.route?.destinationCity,
      b.schedule?.bus?.registrationNumber,
      ...(b.seatNumbers || []),
    ])
  );
  const filteredCar = carBookings.filter((c) =>
    matchesSearch(search, [
      c.bookingCode,
      c.car?.name,
      c.car?.registrationNumber,
      c.pickupLocation,
      c.destination,
    ])
  );

  res.json({ success: true, data: { busBookings: filteredBus, carBookings: filteredCar } });
});

const settleCounterBooking = asyncHandler(async (req, res) => {
  const { type = 'bus' } = req.body || {};
  if (type === 'car') {
    const booking = await CarBooking.findById(req.params.id);
    if (!booking) throw new AppError('Car booking not found.', 404, 'BOOKING_NOT_FOUND');
    booking.paymentStatus = 'paid';
    booking.status = 'confirmed';
    booking.expiresAt = null;
    await booking.save();
    await Payment.findOneAndUpdate(
      { bookingModel: 'CarBooking', bookingId: booking._id },
      { $set: { status: 'paid', gatewayMessage: `Settled at Mardan Adda counter by ${req.user.fullName}` } }
    );
    return res.json({ success: true, data: { booking } });
  }

  const booking = await BusBooking.findById(req.params.id);
  if (!booking) throw new AppError('Bus booking not found.', 404, 'BOOKING_NOT_FOUND');
  booking.paymentStatus = 'paid';
  booking.status = 'confirmed';
  booking.expiresAt = null;
  await booking.save();
  await BusSeat.updateMany({ booking: booking._id }, { $set: { status: 'booked', lockedUntil: null } });
  await Payment.findOneAndUpdate(
    { bookingModel: 'BusBooking', bookingId: booking._id },
    { $set: { status: 'paid', gatewayMessage: `Settled at Mardan Adda counter by ${req.user.fullName}` } }
  );
  return res.json({ success: true, data: { booking } });
});

const getDriverTrips = asyncHandler(async (req, res) => {
  const filter = req.user.role === 'driver' ? { driver: req.user._id } : {};
  let schedules = await BusSchedule.find(filter)
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route')
    .populate('driver', 'fullName phone licenseNumber')
    .sort({ departureTime: 1 })
    .limit(40);

  // If a newly created driver has no assigned schedules yet, show active schedules so they can inspect board
  if (schedules.length === 0 && req.user.role === 'driver') {
    schedules = await BusSchedule.find({ status: { $in: ['scheduled', 'boarding', 'departed'] } })
      .populate({ path: 'bus', populate: { path: 'company' } })
      .populate('route')
      .populate('driver', 'fullName phone licenseNumber')
      .sort({ departureTime: 1 })
      .limit(10);
  }

  const enriched = await enrichSchedulesWithSeats(schedules);
  res.json({ success: true, data: { trips: enriched } });
});

const getTripManifest = asyncHandler(async (req, res) => {
  const bookings = await BusBooking.find({
    schedule: req.params.scheduleId,
    status: { $ne: 'cancelled' },
  }).sort({ createdAt: 1 });

  const passengers = [];
  for (const b of bookings) {
    for (const p of b.passengers || []) {
      passengers.push({
        bookingId: b._id,
        bookingCode: b.bookingCode,
        seatNumber: p.seatNumber,
        name: p.name,
        phone: p.contactPhone || b.contactPhone,
        gender: p.gender,
        paymentStatus: b.paymentStatus,
        totalPkr: b.totalPkr,
      });
    }
  }
  res.json({ success: true, data: { passengers, bookingsCount: bookings.length } });
});

const listExpenses = asyncHandler(async (req, res) => {
  const filter = req.user.role === 'driver' ? { driver: req.user._id } : {};
  const bounds = getDateBounds(req.query.dateFilter, req.query.date);
  if (bounds) filter.createdAt = bounds;
  if (req.query.status && req.query.status !== 'all') filter.status = req.query.status;

  const expenses = await TripExpense.find(filter)
    .populate('driver', 'fullName phone')
    .populate({ path: 'schedule', populate: [{ path: 'route' }, { path: 'bus' }] })
    .sort({ createdAt: -1 })
    .limit(100);

  const search = req.query.search;
  const filtered = expenses.filter((e) =>
    matchesSearch(search, [
      e.driver?.fullName,
      e.vehicleLabel,
      e.category,
      e.notes,
      e.schedule?.route?.originCity,
      e.schedule?.route?.destinationCity,
    ])
  );

  res.json({ success: true, data: { expenses: filtered } });
});

const createExpense = asyncHandler(async (req, res) => {
  const { scheduleId, vehicleLabel, category, amountPkr, notes } = req.body;
  if (!amountPkr || Number(amountPkr) <= 0) {
    throw new AppError('Valid amount in PKR is required.', 400, 'VALIDATION_ERROR');
  }
  const expense = await TripExpense.create({
    driver: req.user.role === 'driver' ? req.user._id : (req.body.driverId || req.user._id),
    schedule: scheduleId || null,
    vehicleLabel: vehicleLabel || '',
    category: category || 'fuel',
    amountPkr: Number(amountPkr),
    notes: notes || '',
    loggedBy: req.user._id,
  });

  const populated = await TripExpense.findById(expense._id)
    .populate('driver', 'fullName phone')
    .populate({ path: 'schedule', populate: [{ path: 'route' }, { path: 'bus' }] });

  res.status(201).json({ success: true, data: { expense: populated } });
});

const updateExpenseStatus = asyncHandler(async (req, res) => {
  const { status } = req.body;
  if (!['pending', 'approved', 'rejected'].includes(status)) {
    throw new AppError('Invalid expense status.', 400, 'INVALID_STATUS');
  }
  const expense = await TripExpense.findByIdAndUpdate(
    req.params.id,
    { $set: { status } },
    { new: true }
  )
    .populate('driver', 'fullName phone')
    .populate({ path: 'schedule', populate: [{ path: 'route' }, { path: 'bus' }] });

  if (!expense) throw new AppError('Expense record not found.', 404, 'NOT_FOUND');
  res.json({ success: true, data: { expense } });
});

async function computeRoznamchaSummary(dateKey) {
  const bounds = getDateBounds(null, dateKey);
  const [busBookings, carBookings, schedules, expenses] = await Promise.all([
    BusBooking.find({
      createdAt: bounds,
      status: { $ne: 'cancelled' },
      paymentStatus: 'paid',
    }),
    CarBooking.find({
      createdAt: bounds,
      status: { $ne: 'cancelled' },
      paymentStatus: 'paid',
    }),
    BusSchedule.find({ departureTime: bounds }),
    TripExpense.find({ createdAt: bounds, status: 'approved' }),
  ]);

  const busRevenuePkr = busBookings.reduce((s, b) => s + (b.totalPkr || 0), 0);
  const carRevenuePkr = carBookings.reduce((s, c) => s + (c.totalPkr || 0), 0);
  const totalCollectionPkr = busRevenuePkr + carRevenuePkr;
  const addaCommissionPkr = schedules.reduce((s, sch) => s + (sch.addaCommissionPkr || 0), 0);
  const approvedExpensesPkr = expenses.reduce((s, e) => s + (e.amountPkr || 0), 0);
  const netCashHandoverPkr = totalCollectionPkr - approvedExpensesPkr;

  return {
    dateKey,
    busRevenuePkr,
    carRevenuePkr,
    totalCollectionPkr,
    addaCommissionPkr,
    approvedExpensesPkr,
    netCashHandoverPkr,
    busBookingsCount: busBookings.length,
    carBookingsCount: carBookings.length,
  };
}

const getRoznamcha = asyncHandler(async (req, res) => {
  const dateKey = (req.query.date && String(req.query.date).trim()) || new Date().toISOString().slice(0, 10);
  const [liveSummary, closings] = await Promise.all([
    computeRoznamchaSummary(dateKey),
    DailyClosing.find()
      .populate('closedBy', 'fullName role')
      .populate('verifiedBy', 'fullName role')
      .sort({ dateKey: -1, createdAt: -1 })
      .limit(30),
  ]);

  res.json({ success: true, data: { liveSummary, closings } });
});

const submitRoznamcha = asyncHandler(async (req, res) => {
  const dateKey = (req.body.dateKey && String(req.body.dateKey).trim()) || new Date().toISOString().slice(0, 10);
  const summary = await computeRoznamchaSummary(dateKey);
  const cashCountedPkr = Math.max(0, Number(req.body.cashCountedPkr ?? summary.netCashHandoverPkr) || 0);
  const variancePkr = cashCountedPkr - summary.netCashHandoverPkr;

  const closing = await DailyClosing.create({
    dateKey,
    closedBy: req.user._id,
    busRevenuePkr: summary.busRevenuePkr,
    carRevenuePkr: summary.carRevenuePkr,
    totalCollectionPkr: summary.totalCollectionPkr,
    addaCommissionPkr: summary.addaCommissionPkr,
    approvedExpensesPkr: summary.approvedExpensesPkr,
    netCashHandoverPkr: summary.netCashHandoverPkr,
    cashCountedPkr,
    variancePkr,
    notes: req.body.notes || '',
    status: 'submitted',
  });

  const populated = await DailyClosing.findById(closing._id)
    .populate('closedBy', 'fullName role')
    .populate('verifiedBy', 'fullName role');

  res.status(201).json({ success: true, data: { closing: populated } });
});

const verifyRoznamcha = asyncHandler(async (req, res) => {
  const closing = await DailyClosing.findByIdAndUpdate(
    req.params.id,
    {
      $set: {
        status: 'verified',
        verifiedBy: req.user._id,
        verifiedAt: new Date(),
      },
    },
    { new: true }
  )
    .populate('closedBy', 'fullName role')
    .populate('verifiedBy', 'fullName role');

  if (!closing) throw new AppError('Daily closing record not found.', 404, 'NOT_FOUND');
  res.json({ success: true, data: { closing } });
});

const listSettlements = asyncHandler(async (req, res) => {
  const scheduleFilter = req.user.role === 'driver' ? { driver: req.user._id } : {};
  const schedules = await BusSchedule.find(scheduleFilter)
    .populate('bus', 'name registrationNumber')
    .populate('route', 'originCity destinationCity')
    .populate('driver', 'fullName phone')
    .sort({ departureTime: -1 })
    .limit(40);

  const scheduleIds = schedules.map((s) => s._id);
  const [bookings, expenses, existingSettlements] = await Promise.all([
    BusBooking.find({ schedule: { $in: scheduleIds }, status: { $ne: 'cancelled' } }),
    TripExpense.find({ schedule: { $in: scheduleIds }, status: { $ne: 'rejected' } }),
    TripSettlement.find({ schedule: { $in: scheduleIds } })
      .populate('settledBy', 'fullName'),
  ]);

  const fareBySchedule = new Map();
  for (const b of bookings) {
    const key = String(b.schedule);
    fareBySchedule.set(key, (fareBySchedule.get(key) || 0) + (b.totalPkr || 0));
  }
  const expBySchedule = new Map();
  for (const e of expenses) {
    const key = String(e.schedule);
    expBySchedule.set(key, (expBySchedule.get(key) || 0) + (e.amountPkr || 0));
  }
  const settlementBySchedule = new Map(existingSettlements.map((st) => [String(st.schedule), st]));

  const settlements = schedules.map((sch) => {
    const key = String(sch._id);
    const saved = settlementBySchedule.get(key);
    const grossFarePkr = saved ? saved.grossFarePkr : (fareBySchedule.get(key) || 0);
    const addaCommissionPkr = saved ? saved.addaCommissionPkr : (sch.addaCommissionPkr || 0);
    const driverExpensesPkr = saved ? saved.driverExpensesPkr : (expBySchedule.get(key) || 0);
    const netDriverPayoutPkr = saved
      ? saved.netDriverPayoutPkr
      : grossFarePkr - addaCommissionPkr - driverExpensesPkr;

    return {
      _id: saved?._id || key,
      scheduleId: sch._id,
      queueNumber: sch.queueNumber,
      departureTime: sch.departureTime,
      scheduleStatus: sch.status,
      route: sch.route,
      bus: sch.bus,
      driver: sch.driver,
      grossFarePkr,
      addaCommissionPkr,
      driverExpensesPkr,
      netDriverPayoutPkr,
      status: saved ? saved.status : 'pending',
      notes: saved?.notes || '',
      settledAt: saved?.settledAt || null,
      settledByName: saved?.settledBy?.fullName || '',
    };
  });

  res.json({ success: true, data: { settlements } });
});

const settleTrip = asyncHandler(async (req, res) => {
  const { scheduleId, notes } = req.body;
  const schedule = await BusSchedule.findById(scheduleId);
  if (!schedule) throw new AppError('Schedule not found.', 404, 'SCHEDULE_NOT_FOUND');

  const [bookings, expenses] = await Promise.all([
    BusBooking.find({ schedule: schedule._id, status: { $ne: 'cancelled' } }),
    TripExpense.find({ schedule: schedule._id, status: { $ne: 'rejected' } }),
  ]);

  const grossFarePkr = bookings.reduce((s, b) => s + (b.totalPkr || 0), 0);
  const addaCommissionPkr = schedule.addaCommissionPkr || 0;
  const driverExpensesPkr = expenses.reduce((s, e) => s + (e.amountPkr || 0), 0);
  const netDriverPayoutPkr = grossFarePkr - addaCommissionPkr - driverExpensesPkr;

  const settlement = await TripSettlement.findOneAndUpdate(
    { schedule: schedule._id },
    {
      $set: {
        driver: schedule.driver || null,
        settledBy: req.user._id,
        grossFarePkr,
        addaCommissionPkr,
        driverExpensesPkr,
        netDriverPayoutPkr,
        notes: notes || '',
        status: 'settled',
        settledAt: new Date(),
      },
    },
    { upsert: true, new: true }
  );

  res.status(201).json({ success: true, data: { settlement } });
});

module.exports = {
  getDashboard,
  listStaff,
  createStaff,
  toggleStaffActive,
  listSchedules,
  createSchedule,
  updateScheduleStatus,
  listFleetResources,
  createBus,
  createRoute,
  createCar,
  listBookings,
  settleCounterBooking,
  getDriverTrips,
  getTripManifest,
  listExpenses,
  createExpense,
  updateExpenseStatus,
  getRoznamcha,
  submitRoznamcha,
  verifyRoznamcha,
  listSettlements,
  settleTrip,
};
