const Adda = require('../models/Adda');
const Stand = require('../models/Stand');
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
const ChatMessage = require('../models/ChatMessage');
const ActivityLog = require('../models/ActivityLog');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');
const { ensureSeatsForSchedule } = require('../services/seatGeneratorService');
const { buildAddaScope, isSuperAdmin } = require('../middleware/authMiddleware');
const { recordActivity } = require('../utils/activityHelper');
const { getOnlineUserIds } = require('../realtime/socketServer');
const {
  toPktDateKey,
  toPktMonthKey,
  getDateBounds,
  isValidObjectId,
} = require('../utils/pkDateUtils');

function matchesSearch(q, fields) {
  if (!q) return true;
  const needle = String(q).trim().toLowerCase();
  if (!needle) return true;
  return fields.some((f) => String(f || '').toLowerCase().includes(needle));
}

function refId(val) {
  if (!val) return '';
  return String(val._id || val);
}

async function resolveStandWithinAdda(standId, addaId) {
  if (!standId) return null;
  if (!isValidObjectId(standId)) {
    throw new AppError('Invalid stand identifier.', 400, 'INVALID_STAND');
  }
  const stand = await Stand.findOne({ _id: standId, adda: addaId });
  if (!stand) {
    throw new AppError('Selected stand does not belong to this Adda.', 403, 'FORBIDDEN');
  }
  return stand;
}

async function enrichSchedulesWithSeats(schedules) {
  const scheduleIds = schedules.map((s) => s._id);
  const counts = await BusSeat.aggregate([
    { $match: { schedule: { $in: scheduleIds } } },
    {
      $group: {
        _id: '$schedule',
        totalSeats: { $sum: 1 },
        availableSeats: { $sum: { $cond: [{ $eq: ['$status', 'available'] }, 1, 0] } },
        bookedSeats: { $sum: { $cond: [{ $ne: ['$status', 'available'] }, 1, 0] } },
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

function buildManagerAnalytics(busBookings, carBookings, expenses, stands) {
  const paidBus = busBookings.filter((b) => b.status !== 'cancelled' && b.paymentStatus === 'paid');
  const paidCar = carBookings.filter((c) => c.status !== 'cancelled' && c.paymentStatus === 'paid');
  const approvedExp = expenses.filter((e) => e.status === 'approved');
  const now = new Date();

  const dailyMap = new Map();
  for (let i = 6; i >= 0; i -= 1) {
    const k = toPktDateKey(new Date(now.getTime() - i * 86400000));
    dailyMap.set(k, { label: k.slice(5), revenue: 0, expenses: 0 });
  }
  for (const b of paidBus) {
    const k = toPktDateKey(b.createdAt);
    if (dailyMap.has(k)) dailyMap.get(k).revenue += b.totalPkr || 0;
  }
  for (const c of paidCar) {
    const k = toPktDateKey(c.createdAt);
    if (dailyMap.has(k)) dailyMap.get(k).revenue += c.totalPkr || 0;
  }
  for (const e of approvedExp) {
    const k = toPktDateKey(e.expenseDate || e.createdAt);
    if (dailyMap.has(k)) dailyMap.get(k).expenses += e.amountPkr || 0;
  }

  const weeklyMap = new Map();
  for (let w = 3; w >= 0; w -= 1) {
    weeklyMap.set(w, { label: w === 0 ? 'This Wk' : `W-${w}`, revenue: 0, expenses: 0 });
  }
  const bucketWeek = (dt) => {
    const diff = Math.floor((now.getTime() - new Date(dt).getTime()) / 86400000);
    if (diff < 0) return 0;
    const w = Math.floor(diff / 7);
    return w <= 3 ? w : null;
  };
  for (const b of paidBus) {
    const w = bucketWeek(b.createdAt);
    if (w !== null && weeklyMap.has(w)) weeklyMap.get(w).revenue += b.totalPkr || 0;
  }
  for (const c of paidCar) {
    const w = bucketWeek(c.createdAt);
    if (w !== null && weeklyMap.has(w)) weeklyMap.get(w).revenue += c.totalPkr || 0;
  }
  for (const e of approvedExp) {
    const w = bucketWeek(e.expenseDate || e.createdAt);
    if (w !== null && weeklyMap.has(w)) weeklyMap.get(w).expenses += e.amountPkr || 0;
  }

  const monthlyMap = new Map();
  for (let m = 5; m >= 0; m -= 1) {
    const d = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() - m, 15));
    const k = toPktMonthKey(d);
    monthlyMap.set(k, { label: k.slice(2), revenue: 0, expenses: 0 });
  }
  for (const b of paidBus) {
    const k = toPktMonthKey(b.createdAt);
    if (monthlyMap.has(k)) monthlyMap.get(k).revenue += b.totalPkr || 0;
  }
  for (const c of paidCar) {
    const k = toPktMonthKey(c.createdAt);
    if (monthlyMap.has(k)) monthlyMap.get(k).revenue += c.totalPkr || 0;
  }
  for (const e of approvedExp) {
    const k = toPktMonthKey(e.expenseDate || e.createdAt);
    if (monthlyMap.has(k)) monthlyMap.get(k).expenses += e.amountPkr || 0;
  }

  const standRevenue = stands.map((st) => {
    const sid = String(st._id);
    const rev =
      paidBus.filter((b) => refId(b.stand) === sid).reduce((s, b) => s + (b.totalPkr || 0), 0) +
      paidCar.filter((c) => refId(c.stand) === sid).reduce((s, c) => s + (c.totalPkr || 0), 0);
    const exp = approvedExp.filter((e) => refId(e.stand) === sid).reduce((s, e) => s + (e.amountPkr || 0), 0);
    return {
      standId: st._id,
      name: st.name,
      code: st.code,
      revenue: rev,
      expenses: exp,
      profit: rev - exp,
    };
  });

  return {
    dailyRevenue: Array.from(dailyMap.values()),
    weeklyRevenue: Array.from(weeklyMap.values()),
    monthlyRevenue: Array.from(monthlyMap.values()),
    standRevenue,
  };
}

const getDashboard = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req, { allowOptionalStandQuery: true });
  const addaId = scope.adda;
  const staffFilter = addaId
    ? { adda: addaId, role: { $in: ['manager', 'driver', 'monshi'] } }
    : { role: { $in: ['manager', 'driver', 'monshi'] } };
  const standFilter = addaId ? { adda: addaId } : {};

  const [
    addaDoc,
    stands,
    staffUsers,
    activeBuses,
    pendingVehiclesCount,
    activeCars,
    activeRoutes,
    schedules,
    busBookings,
    carBookings,
    expenses,
    settlements,
    activities,
  ] = await Promise.all([
    addaId ? Adda.findById(addaId) : Promise.resolve(null),
    Stand.find(standFilter).sort({ createdAt: 1 }),
    User.find(staffFilter).sort({ createdAt: -1 }),
    Bus.countDocuments({ ...scope, isActive: true, approvalStatus: 'approved' }),
    Bus.countDocuments({ ...scope, approvalStatus: 'pending' }),
    Car.countDocuments({ ...scope, isAvailable: true }),
    BusRoute.countDocuments({ ...standFilter, isActive: true }),
    BusSchedule.find(scope)
      .populate({ path: 'bus', populate: { path: 'company' } })
      .populate('route')
      .populate('stand', 'name code')
      .populate('driver', 'fullName phone licenseNumber')
      .sort({ queueNumber: 1, departureTime: 1 })
      .limit(30),
    BusBooking.find({ ...scope, status: { $ne: 'cancelled' } })
      .populate({ path: 'schedule', populate: [{ path: 'bus' }, { path: 'route' }] })
      .sort({ createdAt: -1 })
      .limit(120),
    CarBooking.find({ ...scope, status: { $ne: 'cancelled' } })
      .populate('car')
      .sort({ createdAt: -1 })
      .limit(80),
    TripExpense.find(scope)
      .populate('driver', 'fullName phone')
      .populate('stand', 'name code')
      .populate({ path: 'schedule', populate: [{ path: 'route' }, { path: 'bus' }] })
      .sort({ createdAt: -1 })
      .limit(120),
    TripSettlement.find(scope).select('schedule status'),
    ActivityLog.find(scope).sort({ createdAt: -1 }).limit(12),
  ]);

  // Strict Financial Rule: ONLY count paymentStatus === 'paid' as confirmed revenue!
  const paidBus = busBookings.filter((b) => b.paymentStatus === 'paid');
  const paidCar = carBookings.filter((c) => c.paymentStatus === 'paid');
  const todayKey = toPktDateKey();

  const totalBusRevenuePkr = paidBus.reduce((sum, b) => sum + (b.totalPkr || 0), 0);
  const totalCarRevenuePkr = paidCar.reduce((sum, c) => sum + (c.totalPkr || 0), 0);
  const totalRevenuePkr = totalBusRevenuePkr + totalCarRevenuePkr;

  const todayRevenuePkr =
    paidBus.filter((b) => toPktDateKey(b.createdAt) === todayKey).reduce((s, b) => s + (b.totalPkr || 0), 0) +
    paidCar.filter((c) => toPktDateKey(c.createdAt) === todayKey).reduce((s, c) => s + (c.totalPkr || 0), 0);

  const approvedExpenses = expenses.filter((e) => e.status === 'approved');
  const totalExpensesPkr = approvedExpenses.reduce((sum, e) => sum + (e.amountPkr || 0), 0);
  const todayExpensesPkr = approvedExpenses
    .filter((e) => toPktDateKey(e.expenseDate || e.createdAt) === todayKey)
    .reduce((s, e) => s + (e.amountPkr || 0), 0);

  const totalCommissionPkr = schedules.reduce((sum, s) => sum + (s.addaCommissionPkr || 0), 0);
  const settledSet = new Set(settlements.filter((st) => st.status === 'settled').map((st) => String(st.schedule)));
  const pendingSettlementsCount = schedules.filter((sc) => sc.status !== 'cancelled' && !settledSet.has(String(sc._id))).length;

  const approvedStaff = staffUsers.filter((u) => u.approvalStatus === 'approved' && u.isActive);
  const staffCounts = {
    manager: approvedStaff.filter((u) => u.role === 'manager').length,
    monshi: approvedStaff.filter((u) => u.role === 'monshi').length,
    driver: approvedStaff.filter((u) => u.role === 'driver').length,
  };

  const analytics = buildManagerAnalytics(busBookings, carBookings, expenses, stands);

  res.json({
    success: true,
    data: {
      adda: addaDoc,
      summary: {
        totalRevenuePkr,
        todayRevenuePkr,
        totalBusRevenuePkr,
        totalCarRevenuePkr,
        totalCommissionPkr,
        totalExpensesPkr,
        todayExpensesPkr,
        netRevenuePkr: totalRevenuePkr - totalExpensesPkr,
        todayNetProfitPkr: todayRevenuePkr - todayExpensesPkr,
        activeBuses,
        activeCars,
        activeRoutes,
        totalBusStands: stands.filter((st) => st.status === 'active').length,
        totalSchedules: schedules.length,
        totalBookings: busBookings.length + carBookings.length,
        pendingExpensesCount: expenses.filter((e) => e.status === 'pending').length,
        pendingStaffCount: staffUsers.filter((u) => u.approvalStatus === 'pending').length,
        pendingVehiclesCount,
        pendingSettlementsCount,
        staffCounts,
      },
      analytics,
      schedules: await enrichSchedulesWithSeats(schedules.slice(0, 12)),
      recentBusBookings: busBookings.slice(0, 10),
      recentExpenses: expenses.slice(0, 10),
      recentActivities: activities,
    },
  });
});

// Stand Management (Manager)
const listStands = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const standFilter = scope.adda ? { adda: scope.adda } : {};
  const [stands, staff, buses, schedules, busBookings, carBookings, expenses] = await Promise.all([
    Stand.find(standFilter).populate('adda', 'name code').sort({ createdAt: 1 }),
    User.find({ ...standFilter, approvalStatus: 'approved' }).select('role stand fullName isActive'),
    Bus.find(standFilter).select('stand approvalStatus'),
    BusSchedule.find(standFilter).select('stand status'),
    BusBooking.find({ ...standFilter, status: { $ne: 'cancelled' }, paymentStatus: 'paid' }).select('stand totalPkr'),
    CarBooking.find({ ...standFilter, status: { $ne: 'cancelled' }, paymentStatus: 'paid' }).select('stand totalPkr'),
    TripExpense.find({ ...standFilter, status: 'approved' }).select('stand amountPkr'),
  ]);

  const rows = stands.map((st) => {
    const sid = String(st._id);
    const rev =
      busBookings.filter((b) => refId(b.stand) === sid).reduce((s, b) => s + (b.totalPkr || 0), 0) +
      carBookings.filter((c) => refId(c.stand) === sid).reduce((s, c) => s + (c.totalPkr || 0), 0);
    const exp = expenses.filter((e) => refId(e.stand) === sid).reduce((s, e) => s + (e.amountPkr || 0), 0);
    return {
      ...st.toObject(),
      monshisCount: staff.filter((u) => refId(u.stand) === sid && u.role === 'monshi' && u.isActive).length,
      driversCount: staff.filter((u) => refId(u.stand) === sid && u.role === 'driver' && u.isActive).length,
      vehiclesCount: buses.filter((b) => refId(b.stand) === sid && b.approvalStatus === 'approved').length,
      activeQueuesCount: schedules.filter((sc) => refId(sc.stand) === sid && sc.status !== 'cancelled').length,
      revenuePkr: rev,
      expensesPkr: exp,
      netProfitPkr: rev - exp,
    };
  });

  res.json({ success: true, data: { stands: rows } });
});

const createStand = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const addaId = scope.adda || req.body.addaId;
  if (!addaId) throw new AppError('Adda scope is required.', 400, 'ADDA_NOT_ASSIGNED');

  const { name, code, location = '', description = '', status = 'active' } = req.body;
  if (!name || !String(name).trim()) {
    throw new AppError('Stand name is required.', 400, 'VALIDATION_ERROR');
  }
  const adda = await Adda.findById(addaId);
  if (!adda) throw new AppError('Adda not found.', 404, 'ADDA_NOT_FOUND');

  const cleanCode = (code ? String(code) : `${adda.code}-S${Math.floor(10 + Math.random() * 89)}`)
    .trim()
    .toUpperCase();
  const exists = await Stand.findOne({ adda: adda._id, code: cleanCode });
  if (exists) {
    throw new AppError(`Stand code ${cleanCode} already exists in this Adda.`, 409, 'STAND_EXISTS');
  }

  const stand = await Stand.create({
    adda: adda._id,
    name: String(name).trim(),
    code: cleanCode,
    location: String(location).trim(),
    description: String(description).trim(),
    status: status === 'inactive' ? 'inactive' : 'active',
    createdBy: req.user._id,
  });

  await recordActivity({
    actor: req.user,
    action: 'STAND_CREATED',
    addaId: adda._id,
    standId: stand._id,
    targetModel: 'Stand',
    targetId: stand._id,
    summary: `Bus Stand created: ${stand.name} (${stand.code})`,
    realtimeEvent: 'stand:created',
    realtimePayload: { stand },
  });

  res.status(201).json({ success: true, data: { stand } });
});

const updateStand = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const filter = scope.adda ? { _id: req.params.id, adda: scope.adda } : { _id: req.params.id };
  const stand = await Stand.findOne(filter);
  if (!stand) throw new AppError('Bus Stand not found.', 404, 'STAND_NOT_FOUND');

  const { name, location, description, status } = req.body;
  if (name !== undefined) stand.name = String(name).trim();
  if (location !== undefined) stand.location = String(location).trim();
  if (description !== undefined) stand.description = String(description).trim();
  if (status && ['active', 'inactive'].includes(status)) stand.status = status;
  await stand.save();

  await recordActivity({
    actor: req.user,
    action: 'STAND_UPDATED',
    addaId: stand.adda,
    standId: stand._id,
    targetModel: 'Stand',
    targetId: stand._id,
    summary: `Bus Stand updated: ${stand.name}`,
    realtimeEvent: 'stand:updated',
    realtimePayload: { stand },
  });

  res.json({ success: true, data: { stand } });
});

const toggleStandStatus = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const filter = scope.adda ? { _id: req.params.id, adda: scope.adda } : { _id: req.params.id };
  const stand = await Stand.findOne(filter);
  if (!stand) throw new AppError('Bus Stand not found.', 404, 'STAND_NOT_FOUND');

  stand.status = stand.status === 'active' ? 'inactive' : 'active';
  await stand.save();

  await recordActivity({
    actor: req.user,
    action: 'STAND_STATUS_TOGGLED',
    addaId: stand.adda,
    standId: stand._id,
    targetModel: 'Stand',
    targetId: stand._id,
    summary: `Bus Stand ${stand.name} marked ${stand.status}`,
    realtimeEvent: 'stand:updated',
    realtimePayload: { stand },
  });

  res.json({ success: true, data: { stand } });
});

const getStandDetails = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const filter = scope.adda ? { _id: req.params.id, adda: scope.adda } : { _id: req.params.id };
  const stand = await Stand.findOne(filter).populate('adda', 'name code city');
  if (!stand) throw new AppError('Bus Stand not found.', 404, 'STAND_NOT_FOUND');

  const [staff, vehicles, schedules, busBookings, carBookings, expenses, activities] = await Promise.all([
    User.find({ adda: stand.adda._id || stand.adda, stand: stand._id }).select('fullName role phone email assignedVehicle approvalStatus isActive'),
    Bus.find({ stand: stand._id }).populate('ownerDriver', 'fullName phone'),
    BusSchedule.find({ stand: stand._id })
      .populate('bus', 'name registrationNumber')
      .populate('route', 'originCity destinationCity')
      .populate('driver', 'fullName phone')
      .sort({ queueNumber: 1, departureTime: -1 })
      .limit(40),
    BusBooking.find({ stand: stand._id }).sort({ createdAt: -1 }).limit(60),
    CarBooking.find({ stand: stand._id }).sort({ createdAt: -1 }).limit(60),
    TripExpense.find({ stand: stand._id }).populate('driver', 'fullName').sort({ createdAt: -1 }).limit(40),
    ActivityLog.find({ stand: stand._id }).sort({ createdAt: -1 }).limit(20),
  ]);

  const paidRev =
    busBookings.filter((b) => b.status !== 'cancelled' && b.paymentStatus === 'paid').reduce((s, b) => s + (b.totalPkr || 0), 0) +
    carBookings.filter((c) => c.status !== 'cancelled' && c.paymentStatus === 'paid').reduce((s, c) => s + (c.totalPkr || 0), 0);
  const approvedExp = expenses.filter((e) => e.status === 'approved').reduce((s, e) => s + (e.amountPkr || 0), 0);

  res.json({
    success: true,
    data: {
      stand,
      monshis: staff.filter((u) => u.role === 'monshi'),
      drivers: staff.filter((u) => u.role === 'driver'),
      vehicles,
      schedules: await enrichSchedulesWithSeats(schedules),
      financials: {
        revenuePkr: paidRev,
        expensesPkr: approvedExp,
        netProfitPkr: paidRev - approvedExp,
      },
      recentActivities: activities,
    },
  });
});

// Staff Management (Manager scoped to own Adda)
const listStaff = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req, { allowOptionalStandQuery: true });
  const filter = {
    ...(scope.adda ? { adda: scope.adda } : {}),
    ...(scope.stand ? { stand: scope.stand } : {}),
    role: req.user.role === 'manager' ? { $in: ['monshi', 'driver', 'manager'] } : { $in: ['manager', 'driver', 'monshi'] },
  };
  if (req.query.approvalStatus && req.query.approvalStatus !== 'all') {
    filter.approvalStatus = req.query.approvalStatus;
  }

  const staff = await User.find(filter)
    .populate('stand', 'name code')
    .populate('adda', 'name code')
    .sort({ approvalStatus: -1, role: 1, createdAt: -1 });
  res.json({ success: true, data: { staff } });
});

const createStaff = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const addaId = scope.adda;
  const { fullName, email, phone, password, role, city, licenseNumber, assignedVehicle, standId } = req.body;
  if (!['manager', 'driver', 'monshi'].includes(role)) {
    throw new AppError('Role must be manager, driver, or monshi.', 400, 'INVALID_ROLE');
  }
  if (!fullName || !email || !phone || !password || password.length < 6) {
    throw new AppError('Name, email, phone, and password (min 6 chars) are required.', 400, 'VALIDATION_ERROR');
  }

  let resolvedStand = null;
  if (standId) {
    resolvedStand = await resolveStandWithinAdda(standId, addaId);
  } else if (role === 'monshi' || role === 'driver') {
    resolvedStand = await Stand.findOne({ adda: addaId, status: 'active' }).sort({ createdAt: 1 });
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
    adda: addaId || null,
    stand: resolvedStand?._id || null,
    approvalStatus: 'approved',
    approvedBy: req.user._id,
    approvedAt: new Date(),
    city: city || 'Mardan',
    licenseNumber: licenseNumber || '',
    assignedVehicle: assignedVehicle || '',
  });

  await recordActivity({
    actor: req.user,
    action: 'STAFF_CREATED',
    addaId,
    standId: resolvedStand?._id || null,
    targetModel: 'User',
    targetId: user._id,
    summary: `Added staff: ${user.fullName} (${role})`,
    realtimeEvent: 'staff:updated',
    realtimePayload: { userId: user._id },
  });

  const populated = await User.findById(user._id).populate('stand', 'name code').populate('adda', 'name code');
  res.status(201).json({ success: true, data: { user: populated } });
});

const approveStaffMember = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const filter = scope.adda ? { _id: req.params.id, adda: scope.adda } : { _id: req.params.id };
  const target = await User.findOne(filter);
  if (!target) throw new AppError('Staff member not found in your Adda.', 404, 'USER_NOT_FOUND');

  if (!isSuperAdmin(req.user) && !['monshi', 'driver'].includes(target.role)) {
    throw new AppError('Managers can only approve Monshi and Driver requests.', 403, 'FORBIDDEN');
  }

  const { approvalStatus, rejectionReason = '', standId } = req.body;
  if (!['approved', 'rejected'].includes(approvalStatus)) {
    throw new AppError('approvalStatus must be approved or rejected.', 400, 'VALIDATION_ERROR');
  }

  if (standId) {
    const stand = await resolveStandWithinAdda(standId, target.adda);
    target.stand = stand._id;
  }

  target.approvalStatus = approvalStatus;
  target.isVerified = approvalStatus === 'approved';
  target.approvedBy = req.user._id;
  target.approvedAt = new Date();
  target.rejectionReason = approvalStatus === 'rejected' ? String(rejectionReason).trim() : '';
  await target.save();

  if (target.role === 'driver' && approvalStatus === 'approved') {
    await Bus.updateMany(
      { ownerDriver: target._id, adda: target.adda, approvalStatus: 'pending' },
      { $set: { approvalStatus: 'approved', approvedBy: req.user._id } }
    );
  }

  await recordActivity({
    actor: req.user,
    action: approvalStatus === 'approved' ? 'STAFF_APPROVED' : 'STAFF_REJECTED',
    addaId: target.adda,
    standId: target.stand,
    targetModel: 'User',
    targetId: target._id,
    summary: `${target.fullName} (${target.role}) ${approvalStatus}`,
    realtimeEvent: 'staff:approved',
    realtimePayload: { userId: target._id, approvalStatus },
    notifyUsers: [target._id],
    notificationTitle: `Account ${approvalStatus === 'approved' ? 'Approved' : 'Rejected'}`,
    notificationMessage:
      approvalStatus === 'approved'
        ? 'Your account has been approved by your Adda Manager.'
        : `Account rejected: ${target.rejectionReason || 'Contact your Adda Manager.'}`,
    notificationCategory: 'system',
  });

  const populated = await User.findById(target._id).populate('stand', 'name code').populate('adda', 'name code');
  res.json({ success: true, data: { user: populated } });
});

const assignStaffStand = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const filter = scope.adda ? { _id: req.params.id, adda: scope.adda } : { _id: req.params.id };
  const target = await User.findOne(filter);
  if (!target) throw new AppError('Staff member not found in your Adda.', 404, 'USER_NOT_FOUND');

  const { standId, assignedVehicle } = req.body;
  if (standId !== undefined) {
    if (standId) {
      const stand = await resolveStandWithinAdda(standId, target.adda);
      target.stand = stand._id;
    } else {
      target.stand = null;
    }
  }
  if (assignedVehicle !== undefined) {
    target.assignedVehicle = String(assignedVehicle).toUpperCase().trim();
  }
  await target.save();

  await recordActivity({
    actor: req.user,
    action: 'STAFF_ASSIGNED',
    addaId: target.adda,
    standId: target.stand,
    targetModel: 'User',
    targetId: target._id,
    summary: `Updated stand/vehicle assignment for ${target.fullName}`,
    realtimeEvent: 'staff:updated',
    realtimePayload: { userId: target._id },
  });

  const populated = await User.findById(target._id).populate('stand', 'name code').populate('adda', 'name code');
  res.json({ success: true, data: { user: populated } });
});

const toggleStaffActive = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const filter = scope.adda ? { _id: req.params.id, adda: scope.adda } : { _id: req.params.id };
  const user = await User.findOne(filter);
  if (!user) throw new AppError('Staff user not found in your Adda.', 404, 'USER_NOT_FOUND');
  if (String(user._id) === String(req.user._id)) {
    throw new AppError('You cannot deactivate your own active account.', 400, 'SELF_DEACTIVATE');
  }
  user.isActive = !user.isActive;
  await user.save();

  await recordActivity({
    actor: req.user,
    action: 'STAFF_STATUS_TOGGLED',
    addaId: user.adda,
    standId: user.stand,
    targetModel: 'User',
    targetId: user._id,
    summary: `${user.fullName} marked ${user.isActive ? 'active' : 'inactive'}`,
    realtimeEvent: 'staff:updated',
    realtimePayload: { userId: user._id, isActive: user.isActive },
  });

  res.json({ success: true, data: { user } });
});

// Monshi Dashboard
const getMonshiDashboard = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const todayKey = toPktDateKey();

  const [stand, vehiclesCount, schedules, activities] = await Promise.all([
    scope.stand ? Stand.findById(scope.stand).populate('adda', 'name code') : Promise.resolve(null),
    Bus.countDocuments({ ...scope, isActive: true, approvalStatus: 'approved' }),
    BusSchedule.find(scope)
      .populate('bus', 'name registrationNumber busType')
      .populate('route', 'originCity destinationCity')
      .populate('driver', 'fullName phone')
      .sort({ queueNumber: 1, departureTime: 1 })
      .limit(100),
    ActivityLog.find(scope).sort({ createdAt: -1 }).limit(10),
  ]);

  const todayQueues = schedules.filter((sc) => (sc.queueDateKey || toPktDateKey(sc.departureTime)) === todayKey);
  const waitingVehicles = schedules.filter((sc) => sc.status === 'scheduled').length;
  const readyVehicles = schedules.filter((sc) => sc.status === 'boarding').length;
  const dispatchedVehicles = schedules.filter((sc) => sc.status === 'departed').length;
  const completedTrips = schedules.filter((sc) => sc.status === 'completed').length;

  res.json({
    success: true,
    data: {
      stand,
      summary: {
        totalRegisteredVehicles: vehiclesCount,
        waitingVehicles,
        readyVehicles,
        dispatchedVehicles,
        completedTrips,
        todayQueueCount: todayQueues.length,
      },
      todayQueue: await enrichSchedulesWithSeats(schedules.filter((s) => s.status !== 'cancelled').slice(0, 15)),
      recentActivities: activities,
    },
  });
});

// Vehicles directory (scoped to Adda & Stand)
const listVehicles = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req, { allowOptionalStandQuery: true });
  const filter = { ...scope };
  if (req.query.category && req.query.category !== 'All') {
    filter.busType = req.query.category;
  }
  if (req.query.approvalStatus && req.query.approvalStatus !== 'all') {
    filter.approvalStatus = req.query.approvalStatus;
  } else if (req.user.role === 'monshi') {
    filter.approvalStatus = 'approved';
  }

  const buses = await Bus.find(filter)
    .populate('stand', 'name code')
    .populate('ownerDriver', 'fullName phone licenseNumber assignedVehicle')
    .populate('company', 'name code')
    .sort({ approvalStatus: -1, createdAt: -1 });

  const search = req.query.search;
  const filtered = buses.filter((b) =>
    matchesSearch(search, [
      b.name,
      b.registrationNumber,
      b.busType,
      b.vehicleModel,
      b.ownerDriver?.fullName,
      b.ownerDriver?.phone,
      b.stand?.name,
    ])
  );

  res.json({ success: true, data: { vehicles: filtered } });
});

const approveVehicle = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const filter = scope.adda ? { _id: req.params.id, adda: scope.adda } : { _id: req.params.id };
  const bus = await Bus.findOne(filter);
  if (!bus) throw new AppError('Vehicle not found in your Adda.', 404, 'BUS_NOT_FOUND');

  const { approvalStatus, rejectionReason = '' } = req.body;
  if (!['approved', 'rejected'].includes(approvalStatus)) {
    throw new AppError('approvalStatus must be approved or rejected.', 400, 'VALIDATION_ERROR');
  }

  bus.approvalStatus = approvalStatus;
  bus.approvedBy = req.user._id;
  bus.rejectionReason = approvalStatus === 'rejected' ? String(rejectionReason).trim() : '';
  await bus.save();

  await recordActivity({
    actor: req.user,
    action: approvalStatus === 'approved' ? 'VEHICLE_APPROVED' : 'VEHICLE_REJECTED',
    addaId: bus.adda,
    standId: bus.stand,
    targetModel: 'Bus',
    targetId: bus._id,
    summary: `Vehicle ${bus.name} (${bus.registrationNumber}) ${approvalStatus}`,
    realtimeEvent: 'vehicle:approved',
    realtimePayload: { vehicleId: bus._id, approvalStatus },
    notifyUsers: bus.ownerDriver ? [bus.ownerDriver] : [],
    notificationTitle: `Vehicle ${approvalStatus === 'approved' ? 'Approved' : 'Rejected'}`,
    notificationMessage: `${bus.name} (${bus.registrationNumber}) has been ${approvalStatus}.`,
    notificationCategory: 'system',
  });

  const populated = await Bus.findById(bus._id).populate('stand', 'name code').populate('ownerDriver', 'fullName phone');
  res.json({ success: true, data: { vehicle: populated } });
});

// Driver Dashboard & Own Vehicle
const getDriverDashboard = asyncHandler(async (req, res) => {
  const myId = req.user._id;
  const addaId = req.user.adda?._id || req.user.adda || null;
  const standId = req.user.stand?._id || req.user.stand || null;
  const todayKey = toPktDateKey();
  const monthKey = toPktMonthKey();

  const [vehicle, stand, trips, expenses, queueBoard] = await Promise.all([
    Bus.findOne({ ownerDriver: myId }).populate('stand', 'name code').populate('adda', 'name code'),
    standId ? Stand.findById(standId).populate('adda', 'name code') : Promise.resolve(null),
    BusSchedule.find({ driver: myId, ...(addaId ? { adda: addaId } : {}) })
      .populate({ path: 'bus', populate: { path: 'company' } })
      .populate('route')
      .populate('stand', 'name code')
      .sort({ queueNumber: 1, departureTime: 1 })
      .limit(30),
    TripExpense.find({ driver: myId }).sort({ expenseDate: -1, createdAt: -1 }).limit(100),
    BusSchedule.find({
      ...(addaId ? { adda: addaId } : {}),
      ...(standId ? { stand: standId } : {}),
      status: { $in: ['scheduled', 'boarding', 'departed'] },
    })
      .select('queueNumber driver status departureTime')
      .sort({ queueNumber: 1 }),
  ]);

  const activeTrip = trips.find((t) => ['scheduled', 'boarding', 'departed'].includes(t.status)) || trips[0] || null;
  const queueIndex = activeTrip
    ? queueBoard.findIndex((q) => String(q._id) === String(activeTrip._id))
    : -1;

  const todayExpensesPkr = expenses
    .filter((e) => toPktDateKey(e.expenseDate || e.createdAt) === todayKey)
    .reduce((s, e) => s + (e.amountPkr || 0), 0);
  const monthlyExpensesPkr = expenses
    .filter((e) => toPktMonthKey(e.expenseDate || e.createdAt) === monthKey)
    .reduce((s, e) => s + (e.amountPkr || 0), 0);

  let fallbackVehicle = vehicle;
  if (!fallbackVehicle && activeTrip?.bus) {
    fallbackVehicle = activeTrip.bus;
  }

  res.json({
    success: true,
    data: {
      driver: req.user,
      stand,
      vehicle: fallbackVehicle,
      activeTrip: activeTrip ? (await enrichSchedulesWithSeats([activeTrip]))[0] : null,
      queuePosition: queueIndex >= 0 ? queueIndex + 1 : activeTrip?.queueNumber || null,
      waitingAheadCount: queueIndex >= 0 ? queueIndex : 0,
      todayExpensesPkr,
      monthlyExpensesPkr,
      recentTrips: await enrichSchedulesWithSeats(trips.slice(0, 6)),
    },
  });
});

const getDriverVehicle = asyncHandler(async (req, res) => {
  const myId = req.user._id;
  let vehicle = await Bus.findOne({ ownerDriver: myId })
    .populate('stand', 'name code')
    .populate('adda', 'name code');
  if (!vehicle && req.user.assignedVehicle) {
    vehicle = await Bus.findOne({ registrationNumber: req.user.assignedVehicle.toUpperCase() })
      .populate('stand', 'name code')
      .populate('adda', 'name code');
  }
  res.json({ success: true, data: { vehicle } });
});

const updateDriverVehicle = asyncHandler(async (req, res) => {
  const myId = req.user._id;
  const vehicle = await Bus.findOne({ ownerDriver: myId });
  if (!vehicle) {
    throw new AppError('No vehicle registered under your driver account.', 404, 'VEHICLE_NOT_FOUND');
  }
  const { name, vehicleModel, busType, totalSeats, description } = req.body;
  if (name) vehicle.name = String(name).trim();
  if (vehicleModel !== undefined) vehicle.vehicleModel = String(vehicleModel).trim();
  if (description !== undefined) vehicle.description = String(description).trim();
  if (totalSeats && vehicle.approvalStatus === 'pending') {
    vehicle.totalSeats = Math.min(65, Math.max(10, Number(totalSeats)));
  }
  if (busType && ['Sleeper', 'Luxury', 'Standard', 'Executive', 'Hiace', 'Van', 'Coaster'].includes(busType)) {
    vehicle.busType = busType;
  }
  if (req.file) {
    const uploadedUrl = `/uploads/${req.file.filename}`;
    vehicle.primaryImage = uploadedUrl;
    vehicle.images = [uploadedUrl];
  }
  await vehicle.save();

  await recordActivity({
    actor: req.user,
    action: 'VEHICLE_UPDATED',
    addaId: vehicle.adda,
    standId: vehicle.stand,
    targetModel: 'Bus',
    targetId: vehicle._id,
    summary: `Driver updated vehicle details (${vehicle.registrationNumber})`,
  });

  const populated = await Bus.findById(vehicle._id).populate('stand', 'name code').populate('adda', 'name code');
  res.json({ success: true, data: { vehicle: populated } });
});

// Schedules & Strict Unique Queue Operations
const listSchedules = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req, { allowOptionalStandQuery: true });
  const filter = { ...scope };
  if (req.query.status && req.query.status !== 'all') filter.status = req.query.status;
  const bounds = getDateBounds(req.query.dateFilter, req.query.date, req.query.startDate, req.query.endDate);
  if (bounds) filter.departureTime = bounds;

  const schedules = await BusSchedule.find(filter)
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route')
    .populate('stand', 'name code')
    .populate('driver', 'fullName phone licenseNumber assignedVehicle')
    .populate('monshi', 'fullName phone')
    .sort({ queueNumber: 1, departureTime: 1 })
    .limit(120);

  const search = req.query.search;
  const filtered = schedules.filter((s) =>
    matchesSearch(search, [
      s.queueNumber,
      s.bus?.name,
      s.bus?.registrationNumber,
      s.route?.originCity,
      s.route?.destinationCity,
      s.driver?.fullName,
      s.stand?.name,
    ])
  );

  const enriched = await enrichSchedulesWithSeats(filtered);
  res.json({ success: true, data: { schedules: enriched } });
});

async function assertUniqueActiveQueue({ addaId, standId, queueDateKey, queueNumber, excludeScheduleId = null }) {
  const conflictFilter = {
    adda: addaId,
    ...(standId ? { stand: standId } : {}),
    queueDateKey,
    queueNumber: Number(queueNumber),
    status: { $in: ['scheduled', 'boarding', 'departed'] },
  };
  if (excludeScheduleId) {
    conflictFilter._id = { $ne: excludeScheduleId };
  }
  const conflict = await BusSchedule.findOne(conflictFilter);
  if (conflict) {
    throw new AppError(
      `باری نمبر #${queueNumber} آج اس اسٹینڈ پر پہلے سے فعال ہے۔ (Queue #${queueNumber} already active for this stand)`,
      409,
      'QUEUE_NUMBER_CONFLICT'
    );
  }
}

const createSchedule = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const {
    busId,
    routeId,
    driverId,
    standId,
    departureTime,
    arrivalTime,
    basePricePkr,
    addaCommissionPkr,
    queueNumber,
    notes,
  } = req.body;

  const [bus, route] = await Promise.all([
    Bus.findOne({ _id: busId, ...(scope.adda ? { adda: scope.adda } : {}) }),
    BusRoute.findOne({ _id: routeId, ...(scope.adda ? { adda: scope.adda } : {}) }),
  ]);
  if (!bus) throw new AppError('Bus not found in this Adda.', 404, 'BUS_NOT_FOUND');
  if (bus.approvalStatus && bus.approvalStatus !== 'approved') {
    throw new AppError('Vehicle must be approved before joining the operational queue.', 400, 'VEHICLE_NOT_APPROVED');
  }
  if (!route) throw new AppError('Route not found in this Adda.', 404, 'ROUTE_NOT_FOUND');

  const resolvedAdda = bus.adda || scope.adda;
  let resolvedStand = scope.stand || bus.stand || route.stand || null;
  if (req.user.role !== 'monshi' && standId) {
    const validStand = await resolveStandWithinAdda(standId, resolvedAdda);
    resolvedStand = validStand._id;
  }

  const dep = departureTime ? new Date(departureTime) : new Date(Date.now() + 2 * 3600 * 1000);
  const arr = arrivalTime
    ? new Date(arrivalTime)
    : new Date(dep.getTime() + (route.estimatedDurationMinutes || 120) * 60 * 1000);
  const queueDateKey = toPktDateKey(dep);

  let nextQueue;
  if (queueNumber !== undefined && queueNumber !== null && queueNumber !== '') {
    nextQueue = Math.max(1, Number(queueNumber));
    await assertUniqueActiveQueue({
      addaId: resolvedAdda,
      standId: resolvedStand,
      queueDateKey,
      queueNumber: nextQueue,
    });
  } else {
    const maxQueueDoc = await BusSchedule.findOne({
      adda: resolvedAdda,
      ...(resolvedStand ? { stand: resolvedStand } : {}),
      queueDateKey,
      status: { $in: ['scheduled', 'boarding', 'departed'] },
    })
      .sort({ queueNumber: -1 })
      .select('queueNumber');
    nextQueue = (maxQueueDoc?.queueNumber || 0) + 1;
  }

  let finalDriverId = driverId || bus.ownerDriver || null;
  if (finalDriverId) {
    const drv = await User.findOne({ _id: finalDriverId, adda: resolvedAdda, role: 'driver' });
    if (!drv) {
      throw new AppError('Selected driver does not belong to this Adda.', 403, 'FORBIDDEN');
    }
    if (!drv.assignedVehicle && bus.registrationNumber) {
      drv.assignedVehicle = bus.registrationNumber;
      await drv.save();
    }
  }

  const schedule = await BusSchedule.create({
    bus: bus._id,
    adda: resolvedAdda,
    stand: resolvedStand,
    route: route._id,
    driver: finalDriverId,
    monshi: req.user.role === 'monshi' ? req.user._id : null,
    queueNumber: nextQueue,
    queueDateKey,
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
    .populate('stand', 'name code')
    .populate('driver', 'fullName phone licenseNumber');

  await recordActivity({
    actor: req.user,
    action: 'QUEUE_ASSIGNED',
    addaId: resolvedAdda,
    standId: resolvedStand,
    targetModel: 'BusSchedule',
    targetId: schedule._id,
    summary: `Assigned Bari #${nextQueue} to ${bus.name} (${bus.registrationNumber}) for ${route.originCity} → ${route.destinationCity}`,
    realtimeEvent: 'queue:assigned',
    realtimePayload: { schedule: populated },
    notifyUsers: finalDriverId ? [finalDriverId] : [],
    notificationTitle: `Queue Number #${nextQueue} Assigned`,
    notificationMessage: `Bari #${nextQueue}: ${route.originCity} → ${route.destinationCity} (${bus.registrationNumber})`,
    notificationCategory: 'system',
  });

  res.status(201).json({ success: true, data: { schedule: populated } });
});

const updateScheduleStatus = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const { status, queueNumber, driverId } = req.body;
  const schedule = await BusSchedule.findOne({
    _id: req.params.id,
    ...(scope.adda ? { adda: scope.adda } : {}),
  });
  if (!schedule) throw new AppError('Schedule not found in your Adda.', 404, 'SCHEDULE_NOT_FOUND');

  if (req.user.role === 'driver') {
    if (!schedule.driver || String(schedule.driver) !== String(req.user._id)) {
      throw new AppError('Drivers can only update their own assigned trips.', 403, 'FORBIDDEN');
    }
  } else if (req.user.role === 'monshi' && scope.stand && schedule.stand && String(schedule.stand) !== String(scope.stand)) {
    throw new AppError('Monshi can only manage trips in their assigned stand.', 403, 'FORBIDDEN');
  }

  if (queueNumber !== undefined && ['manager', 'monshi', 'admin', 'super_admin'].includes(req.user.role)) {
    const num = Math.max(1, Number(queueNumber));
    const dateKey = schedule.queueDateKey || toPktDateKey(schedule.departureTime);
    await assertUniqueActiveQueue({
      addaId: schedule.adda,
      standId: schedule.stand,
      queueDateKey: dateKey,
      queueNumber: num,
      excludeScheduleId: schedule._id,
    });
    schedule.queueNumber = num;
  }

  if (driverId !== undefined && ['manager', 'monshi', 'admin', 'super_admin'].includes(req.user.role)) {
    if (driverId) {
      const drv = await User.findOne({ _id: driverId, adda: schedule.adda, role: 'driver' });
      if (!drv) throw new AppError('Driver does not belong to this Adda.', 403, 'FORBIDDEN');
      schedule.driver = drv._id;
    } else {
      schedule.driver = null;
    }
  }

  if (status) {
    if (!['scheduled', 'boarding', 'departed', 'completed', 'cancelled'].includes(status)) {
      throw new AppError('Invalid schedule status.', 400, 'INVALID_STATUS');
    }
    schedule.status = status;
    if (status === 'departed') schedule.dispatchedAt = new Date();
    if (status === 'completed') schedule.completedAt = new Date();
  }
  await schedule.save();

  const populated = await BusSchedule.findById(schedule._id)
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route')
    .populate('stand', 'name code')
    .populate('driver', 'fullName phone licenseNumber');

  const isTripEvent = status === 'departed' || status === 'completed';
  await recordActivity({
    actor: req.user,
    action: status === 'completed' ? 'TRIP_COMPLETED' : status === 'departed' ? 'TRIP_STARTED' : 'QUEUE_UPDATED',
    addaId: schedule.adda,
    standId: schedule.stand,
    targetModel: 'BusSchedule',
    targetId: schedule._id,
    summary: `Bari #${schedule.queueNumber} updated${status ? ` (${status})` : ''}`,
    realtimeEvent: isTripEvent ? 'trip:updated' : 'queue:updated',
    realtimePayload: { schedule: populated },
    notifyUsers: schedule.driver ? [schedule.driver] : [],
    notificationTitle: status ? `Trip ${status.toUpperCase()}` : 'Queue Updated',
    notificationMessage: `Bari #${schedule.queueNumber} status is now ${schedule.status}.`,
    notificationCategory: 'system',
  });

  res.json({ success: true, data: { schedule: populated } });
});

const listFleetResources = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req, { allowOptionalStandQuery: true });
  const addaFilter = scope.adda ? { adda: scope.adda } : {};
  const busFilter = { ...scope, approvalStatus: 'approved' };

  const [buses, routes, cars, companies, drivers, stands] = await Promise.all([
    Bus.find(busFilter).populate('company').populate('stand', 'name code').sort({ createdAt: -1 }),
    BusRoute.find(addaFilter).populate('stand', 'name code').sort({ originCity: 1, destinationCity: 1 }),
    Car.find(scope).populate('stand', 'name code').sort({ createdAt: -1 }),
    BusCompany.find().sort({ name: 1 }),
    User.find({ ...addaFilter, role: 'driver', isActive: true, approvalStatus: 'approved' }).select(
      'fullName phone licenseNumber assignedVehicle stand'
    ),
    Stand.find({ ...addaFilter, status: 'active' }).sort({ createdAt: 1 }),
  ]);

  res.json({ success: true, data: { buses, routes, cars, companies, drivers, stands } });
});

const createBus = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const { name, registrationNumber, busType, totalSeats, companyId, description, standId, vehicleModel, driverId } = req.body;
  let company = companyId ? await BusCompany.findById(companyId) : await BusCompany.findOne();
  if (!company) {
    company = await BusCompany.create({ name: 'Mardan Adda Express', code: 'MAE', headquartersCity: 'Mardan' });
  }

  let resolvedStand = scope.stand || null;
  if (standId) {
    const stand = await resolveStandWithinAdda(standId, scope.adda);
    resolvedStand = stand._id;
  } else if (!resolvedStand && scope.adda) {
    const firstStand = await Stand.findOne({ adda: scope.adda, status: 'active' }).sort({ createdAt: 1 });
    resolvedStand = firstStand?._id || null;
  }

  const seatsCount = Number(totalSeats) || 30;
  const layoutType = busType === 'Sleeper' ? 'sleeper_2x1' : busType === 'Luxury' ? 'luxury_2x1' : 'standard_2x2';

  const bus = await Bus.create({
    company: company._id,
    adda: scope.adda || null,
    stand: resolvedStand,
    ownerDriver: driverId || null,
    name: String(name || 'Mardan Coach').trim(),
    registrationNumber: String(registrationNumber || `MRD-${Date.now().toString().slice(-4)}`).toUpperCase().trim(),
    busType: busType || 'Standard',
    vehicleModel: vehicleModel || '',
    layoutType,
    totalSeats: seatsCount,
    amenities: ['AC', 'Charging'],
    primaryImage: busType === 'Sleeper' ? 'asset:sleeper_bus' : 'asset:standard_bus',
    images: [busType === 'Sleeper' ? 'asset:sleeper_bus' : 'asset:standard_bus'],
    description: description || 'Mardan Adda managed vehicle',
    approvalStatus: 'approved',
    approvedBy: req.user._id,
  });

  await recordActivity({
    actor: req.user,
    action: 'VEHICLE_REGISTERED',
    addaId: scope.adda,
    standId: resolvedStand,
    targetModel: 'Bus',
    targetId: bus._id,
    summary: `Added vehicle ${bus.name} (${bus.registrationNumber})`,
    realtimeEvent: 'vehicle:approved',
    realtimePayload: { bus },
  });

  const populated = await Bus.findById(bus._id).populate('company').populate('stand', 'name code');
  res.status(201).json({ success: true, data: { bus: populated } });
});

const createRoute = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const { originCity, destinationCity, originTerminal, destinationTerminal, distanceKm, estimatedDurationMinutes, standId } =
    req.body;
  if (!originCity || !destinationCity) {
    throw new AppError('Origin and destination cities are required.', 400, 'VALIDATION_ERROR');
  }
  const resolvedStand = standId ? (await resolveStandWithinAdda(standId, scope.adda))._id : scope.stand || null;

  const route = await BusRoute.create({
    adda: scope.adda || null,
    stand: resolvedStand,
    originCity: String(originCity).trim(),
    destinationCity: String(destinationCity).trim(),
    originTerminal: originTerminal || `${originCity} Adda`,
    destinationTerminal: destinationTerminal || `${destinationCity} Terminal`,
    distanceKm: Number(distanceKm) || 65,
    estimatedDurationMinutes: Number(estimatedDurationMinutes) || 90,
  });

  await recordActivity({
    actor: req.user,
    action: 'ROUTE_CREATED',
    addaId: scope.adda,
    standId: resolvedStand,
    targetModel: 'BusRoute',
    targetId: route._id,
    summary: `Route added: ${route.originCity} → ${route.destinationCity}`,
  });

  res.status(201).json({ success: true, data: { route } });
});

const createCar = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const { name, brand, model, year, registrationNumber, category, passengerCapacity, pricePerDayPkr, city, standId } = req.body;
  const resolvedStand = standId ? (await resolveStandWithinAdda(standId, scope.adda))._id : scope.stand || null;

  const car = await Car.create({
    adda: scope.adda || null,
    stand: resolvedStand,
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
  const scope = buildAddaScope(req, { allowOptionalStandQuery: true });
  const filter = { ...scope };
  const bounds = getDateBounds(req.query.dateFilter, req.query.date, req.query.startDate, req.query.endDate);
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
      .limit(80),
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
    matchesSearch(search, [c.bookingCode, c.car?.name, c.car?.registrationNumber, c.pickupLocation, c.destination])
  );

  res.json({ success: true, data: { busBookings: filteredBus, carBookings: filteredCar } });
});

const settleCounterBooking = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const { type = 'bus' } = req.body || {};

  if (type === 'car') {
    const booking = await CarBooking.findOne({ _id: req.params.id, ...(scope.adda ? { adda: scope.adda } : {}) });
    if (!booking) throw new AppError('Car booking not found in your Adda.', 404, 'BOOKING_NOT_FOUND');
    if (booking.status === 'cancelled') throw new AppError('Cancelled booking cannot be settled.', 400, 'BOOKING_CANCELLED');

    booking.paymentStatus = 'paid';
    booking.status = 'confirmed';
    booking.expiresAt = null;
    await booking.save();

    await Payment.findOneAndUpdate(
      { bookingModel: 'CarBooking', bookingId: booking._id },
      { $set: { status: 'paid', gatewayMessage: `Settled at Adda counter by ${req.user.fullName}` } }
    );

    await recordActivity({
      actor: req.user,
      action: 'BOOKING_SETTLED',
      addaId: booking.adda,
      standId: booking.stand,
      targetModel: 'CarBooking',
      targetId: booking._id,
      summary: `Settled car booking ${booking.bookingCode} (${booking.totalPkr} PKR)`,
      realtimeEvent: 'revenue:updated',
      realtimePayload: { bookingId: booking._id, bookingCode: booking.bookingCode, totalPkr: booking.totalPkr },
    });

    return res.json({ success: true, data: { booking } });
  }

  const booking = await BusBooking.findOne({ _id: req.params.id, ...(scope.adda ? { adda: scope.adda } : {}) });
  if (!booking) throw new AppError('Bus booking not found in your Adda.', 404, 'BOOKING_NOT_FOUND');
  if (booking.status === 'cancelled') throw new AppError('Cancelled booking cannot be settled.', 400, 'BOOKING_CANCELLED');

  booking.paymentStatus = 'paid';
  booking.status = 'confirmed';
  booking.expiresAt = null;
  await booking.save();

  // Fixed BusSeat field mismatch: BusSeat uses bookedByBooking & heldUntil (plus cover legacy seatIds list!)
  await BusSeat.updateMany(
    {
      $or: [
        { bookedByBooking: booking._id },
        ...(Array.isArray(booking.seatIds) && booking.seatIds.length > 0 ? [{ _id: { $in: booking.seatIds } }] : []),
      ],
    },
    { $set: { status: 'booked', heldUntil: null, bookedByBooking: booking._id } }
  );

  await Payment.findOneAndUpdate(
    { bookingModel: 'BusBooking', bookingId: booking._id },
    { $set: { status: 'paid', gatewayMessage: `Settled at Adda counter by ${req.user.fullName}` } }
  );

  await recordActivity({
    actor: req.user,
    action: 'BOOKING_SETTLED',
    addaId: booking.adda,
    standId: booking.stand,
    targetModel: 'BusBooking',
    targetId: booking._id,
    summary: `Settled bus ticket ${booking.bookingCode} (${booking.totalPkr} PKR)`,
    realtimeEvent: 'revenue:updated',
    realtimePayload: { bookingId: booking._id, bookingCode: booking.bookingCode, totalPkr: booking.totalPkr },
  });

  return res.json({ success: true, data: { booking } });
});

// Strict Driver Isolation: never leak another driver's private trips!
const getDriverTrips = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const filter =
    req.user.role === 'driver'
      ? { driver: req.user._id, ...(scope.adda ? { adda: scope.adda } : {}) }
      : scope;

  const schedules = await BusSchedule.find(filter)
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route')
    .populate('stand', 'name code')
    .populate('driver', 'fullName phone licenseNumber')
    .sort({ queueNumber: 1, departureTime: 1 })
    .limit(50);

  const enriched = await enrichSchedulesWithSeats(schedules);
  res.json({ success: true, data: { trips: enriched } });
});

const getTripManifest = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const schedule = await BusSchedule.findOne({
    _id: req.params.scheduleId,
    ...(scope.adda ? { adda: scope.adda } : {}),
  });
  if (!schedule) throw new AppError('Schedule not found.', 404, 'SCHEDULE_NOT_FOUND');

  if (req.user.role === 'driver' && String(schedule.driver) !== String(req.user._id)) {
    throw new AppError('Drivers can only view manifest for their own assigned trip.', 403, 'FORBIDDEN');
  }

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

// Driver & Adda Expenses
const listExpenses = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req, { allowOptionalStandQuery: true });
  const filter = req.user.role === 'driver' ? { driver: req.user._id } : { ...scope };
  const bounds = getDateBounds(req.query.dateFilter, req.query.date, req.query.startDate, req.query.endDate);
  if (bounds) filter.expenseDate = bounds;
  if (req.query.status && req.query.status !== 'all') filter.status = req.query.status;

  const expenses = await TripExpense.find(filter)
    .populate('driver', 'fullName phone')
    .populate('stand', 'name code')
    .populate({ path: 'schedule', populate: [{ path: 'route' }, { path: 'bus' }] })
    .sort({ expenseDate: -1, createdAt: -1 })
    .limit(150);

  const search = req.query.search;
  const filtered = expenses.filter((e) =>
    matchesSearch(search, [
      e.driver?.fullName,
      e.vehicleLabel,
      e.category,
      e.notes,
      e.route?.originCity,
      e.schedule?.route?.originCity,
      e.schedule?.route?.destinationCity,
    ])
  );

  const todayKey = toPktDateKey();
  const monthKey = toPktMonthKey();
  const todayTotalPkr = filtered
    .filter((e) => toPktDateKey(e.expenseDate || e.createdAt) === todayKey)
    .reduce((s, e) => s + (e.amountPkr || 0), 0);
  const monthTotalPkr = filtered
    .filter((e) => toPktMonthKey(e.expenseDate || e.createdAt) === monthKey)
    .reduce((s, e) => s + (e.amountPkr || 0), 0);
  const approvedTotalPkr = filtered
    .filter((e) => e.status === 'approved')
    .reduce((s, e) => s + (e.amountPkr || 0), 0);

  res.json({
    success: true,
    data: {
      expenses: filtered,
      summary: {
        todayTotalPkr,
        monthTotalPkr,
        approvedTotalPkr,
        pendingCount: filtered.filter((e) => e.status === 'pending').length,
      },
    },
  });
});

const createExpense = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const { scheduleId, vehicleLabel, category, amountPkr, notes, expenseDate, expenseTime } = req.body;
  const numericAmount = Number(amountPkr);
  if (!numericAmount || numericAmount <= 0) {
    throw new AppError('Expense amount must be greater than zero (PKR).', 400, 'VALIDATION_ERROR');
  }

  const allowedCats = ['fuel', 'food', 'toll', 'maintenance', 'repair', 'parking', 'other'];
  const finalCategory = allowedCats.includes(category) ? category : 'fuel';
  const receiptImageUrl = req.file ? `/uploads/${req.file.filename}` : '';

  const parsedDate = expenseDate ? new Date(expenseDate) : new Date();
  const safeDate = Number.isNaN(parsedDate.getTime()) ? new Date() : parsedDate;

  const expense = await TripExpense.create({
    adda: scope.adda || req.user.adda || null,
    stand: scope.stand || req.user.stand || null,
    driver: req.user.role === 'driver' ? req.user._id : req.body.driverId || req.user._id,
    schedule: scheduleId || null,
    vehicleLabel: vehicleLabel || req.user.assignedVehicle || '',
    category: finalCategory,
    amountPkr: numericAmount,
    expenseDate: safeDate,
    expenseTime: expenseTime ? String(expenseTime).trim() : '',
    receiptImageUrl,
    notes: notes || '',
    loggedBy: req.user._id,
  });

  const populated = await TripExpense.findById(expense._id)
    .populate('driver', 'fullName phone')
    .populate('stand', 'name code')
    .populate({ path: 'schedule', populate: [{ path: 'route' }, { path: 'bus' }] });

  const managers = await User.find({
    adda: expense.adda,
    role: 'manager',
    isActive: true,
    approvalStatus: 'approved',
  }).select('_id');

  await recordActivity({
    actor: req.user,
    action: 'EXPENSE_SUBMITTED',
    addaId: expense.adda,
    standId: expense.stand,
    targetModel: 'TripExpense',
    targetId: expense._id,
    summary: `Expense logged: ${finalCategory} (${numericAmount} PKR) by ${req.user.fullName}`,
    realtimeEvent: 'expense:submitted',
    realtimePayload: { expense: populated },
    notifyUsers: managers.map((m) => m._id),
    notificationTitle: 'New Expense Submitted',
    notificationMessage: `${req.user.fullName} logged PKR ${numericAmount} (${finalCategory}).`,
    notificationCategory: 'system',
  });

  res.status(201).json({ success: true, data: { expense: populated } });
});

const updateExpense = asyncHandler(async (req, res) => {
  const expense = await TripExpense.findById(req.params.id);
  if (!expense) throw new AppError('Expense record not found.', 404, 'NOT_FOUND');

  if (String(expense.driver) !== String(req.user._id) && req.user.role !== 'manager' && !isSuperAdmin(req.user)) {
    throw new AppError('You do not have permission to edit this expense.', 403, 'FORBIDDEN');
  }
  if (expense.status !== 'pending') {
    throw new AppError('Only pending expenses can be edited.', 400, 'EXPENSE_LOCKED');
  }

  const { category, amountPkr, notes, vehicleLabel, expenseDate, expenseTime } = req.body;
  if (amountPkr !== undefined) {
    const val = Number(amountPkr);
    if (!val || val <= 0) throw new AppError('Amount must be greater than zero.', 400, 'VALIDATION_ERROR');
    expense.amountPkr = val;
  }
  if (category && ['fuel', 'food', 'toll', 'maintenance', 'repair', 'parking', 'other'].includes(category)) {
    expense.category = category;
  }
  if (notes !== undefined) expense.notes = String(notes).trim();
  if (vehicleLabel !== undefined) expense.vehicleLabel = String(vehicleLabel).trim();
  if (expenseDate) {
    const d = new Date(expenseDate);
    if (!Number.isNaN(d.getTime())) expense.expenseDate = d;
  }
  if (expenseTime !== undefined) expense.expenseTime = String(expenseTime).trim();
  if (req.file) expense.receiptImageUrl = `/uploads/${req.file.filename}`;

  await expense.save();
  const populated = await TripExpense.findById(expense._id)
    .populate('driver', 'fullName phone')
    .populate('stand', 'name code')
    .populate({ path: 'schedule', populate: [{ path: 'route' }, { path: 'bus' }] });

  res.json({ success: true, data: { expense: populated } });
});

const updateExpenseStatus = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const { status, rejectionReason = '' } = req.body;
  if (!['pending', 'approved', 'rejected'].includes(status)) {
    throw new AppError('Invalid expense status.', 400, 'INVALID_STATUS');
  }
  const filter = scope.adda ? { _id: req.params.id, adda: scope.adda } : { _id: req.params.id };
  const expense = await TripExpense.findOneAndUpdate(
    filter,
    {
      $set: {
        status,
        reviewedBy: req.user._id,
        reviewedAt: new Date(),
        rejectionReason: status === 'rejected' ? String(rejectionReason).trim() : '',
      },
    },
    { new: true }
  )
    .populate('driver', 'fullName phone')
    .populate('stand', 'name code')
    .populate({ path: 'schedule', populate: [{ path: 'route' }, { path: 'bus' }] });

  if (!expense) throw new AppError('Expense record not found in your Adda.', 404, 'NOT_FOUND');

  await recordActivity({
    actor: req.user,
    action: status === 'approved' ? 'EXPENSE_APPROVED' : 'EXPENSE_REJECTED',
    addaId: expense.adda,
    standId: expense.stand,
    targetModel: 'TripExpense',
    targetId: expense._id,
    summary: `Expense ${expense.category} (${expense.amountPkr} PKR) ${status}`,
    realtimeEvent: 'expense:updated',
    realtimePayload: { expense },
    notifyUsers: [expense.driver?._id || expense.driver],
    notificationTitle: `Expense ${status.toUpperCase()}`,
    notificationMessage: `Your PKR ${expense.amountPkr} (${expense.category}) expense was ${status}.`,
    notificationCategory: 'system',
  });

  res.json({ success: true, data: { expense } });
});

// Roznamcha (Daily Closing)
async function computeRoznamchaSummary(dateKey, scope) {
  const bounds = getDateBounds(null, dateKey);
  const [busBookings, carBookings, schedules, expenses] = await Promise.all([
    BusBooking.find({
      ...scope,
      createdAt: bounds,
      status: { $ne: 'cancelled' },
      paymentStatus: 'paid',
    }),
    CarBooking.find({
      ...scope,
      createdAt: bounds,
      status: { $ne: 'cancelled' },
      paymentStatus: 'paid',
    }),
    BusSchedule.find({ ...scope, departureTime: bounds }),
    TripExpense.find({ ...scope, expenseDate: bounds, status: 'approved' }),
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
  const scope = buildAddaScope(req, { allowOptionalStandQuery: true });
  const dateKey = (req.query.date && String(req.query.date).trim()) || toPktDateKey();
  const [liveSummary, closings] = await Promise.all([
    computeRoznamchaSummary(dateKey, scope),
    DailyClosing.find(scope)
      .populate('closedBy', 'fullName role')
      .populate('verifiedBy', 'fullName role')
      .populate('stand', 'name code')
      .sort({ dateKey: -1, createdAt: -1 })
      .limit(30),
  ]);

  res.json({ success: true, data: { liveSummary, closings } });
});

const submitRoznamcha = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const dateKey = (req.body.dateKey && String(req.body.dateKey).trim()) || toPktDateKey();
  const summary = await computeRoznamchaSummary(dateKey, scope);
  const cashCountedPkr = Math.max(0, Number(req.body.cashCountedPkr ?? summary.netCashHandoverPkr) || 0);
  const variancePkr = cashCountedPkr - summary.netCashHandoverPkr;

  const closing = await DailyClosing.create({
    adda: scope.adda || null,
    stand: scope.stand || null,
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

  await recordActivity({
    actor: req.user,
    action: 'ROZNAMCHA_SUBMITTED',
    addaId: scope.adda,
    standId: scope.stand,
    targetModel: 'DailyClosing',
    targetId: closing._id,
    summary: `Roznamcha submitted for ${dateKey}: ${cashCountedPkr} PKR counted`,
    realtimeEvent: 'revenue:updated',
    realtimePayload: { closingId: closing._id },
  });

  const populated = await DailyClosing.findById(closing._id)
    .populate('closedBy', 'fullName role')
    .populate('verifiedBy', 'fullName role')
    .populate('stand', 'name code');

  res.status(201).json({ success: true, data: { closing: populated } });
});

const verifyRoznamcha = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const filter = scope.adda ? { _id: req.params.id, adda: scope.adda } : { _id: req.params.id };
  const closing = await DailyClosing.findOneAndUpdate(
    filter,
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
    .populate('verifiedBy', 'fullName role')
    .populate('stand', 'name code');

  if (!closing) throw new AppError('Daily closing record not found.', 404, 'NOT_FOUND');

  await recordActivity({
    actor: req.user,
    action: 'ROZNAMCHA_VERIFIED',
    addaId: closing.adda,
    standId: closing.stand?._id || closing.stand,
    targetModel: 'DailyClosing',
    targetId: closing._id,
    summary: `Roznamcha for ${closing.dateKey} verified`,
    realtimeEvent: 'revenue:updated',
    realtimePayload: { closingId: closing._id },
  });

  res.json({ success: true, data: { closing } });
});

// Driver Trip Settlements
const listSettlements = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const scheduleFilter = req.user.role === 'driver' ? { ...scope, driver: req.user._id } : scope;
  const schedules = await BusSchedule.find(scheduleFilter)
    .populate('bus', 'name registrationNumber')
    .populate('route', 'originCity destinationCity')
    .populate('stand', 'name code')
    .populate('driver', 'fullName phone')
    .sort({ departureTime: -1 })
    .limit(40);

  const scheduleIds = schedules.map((s) => s._id);
  const [bookings, expenses, existingSettlements] = await Promise.all([
    BusBooking.find({ schedule: { $in: scheduleIds }, status: { $ne: 'cancelled' }, paymentStatus: 'paid' }),
    TripExpense.find({ schedule: { $in: scheduleIds }, status: 'approved' }),
    TripSettlement.find({ schedule: { $in: scheduleIds } }).populate('settledBy', 'fullName'),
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
    const grossFarePkr = saved ? saved.grossFarePkr : fareBySchedule.get(key) || 0;
    const addaCommissionPkr = saved ? saved.addaCommissionPkr : sch.addaCommissionPkr || 0;
    const driverExpensesPkr = saved ? saved.driverExpensesPkr : expBySchedule.get(key) || 0;
    const netDriverPayoutPkr = saved ? saved.netDriverPayoutPkr : grossFarePkr - addaCommissionPkr - driverExpensesPkr;

    return {
      _id: saved?._id || key,
      scheduleId: sch._id,
      queueNumber: sch.queueNumber,
      departureTime: sch.departureTime,
      scheduleStatus: sch.status,
      stand: sch.stand,
      route: sch.route,
      bus: sch.bus,
      driver: sch.driver,
      grossFarePkr,
      addaCommissionPkr,
      driverExpensesPkr,
      netDriverPayoutPkr,
      status: saved ? saved.status : 'pending',
      settledAt: saved?.settledAt || null,
      settledBy: saved?.settledBy || null,
      notes: saved?.notes || '',
    };
  });

  res.json({ success: true, data: { settlements } });
});

const settleTrip = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req);
  const { scheduleId, notes = '' } = req.body;
  const schedule = await BusSchedule.findOne({ _id: scheduleId, ...(scope.adda ? { adda: scope.adda } : {}) });
  if (!schedule) throw new AppError('Schedule not found.', 404, 'SCHEDULE_NOT_FOUND');

  const [bookings, expenses] = await Promise.all([
    BusBooking.find({ schedule: schedule._id, status: { $ne: 'cancelled' }, paymentStatus: 'paid' }),
    TripExpense.find({ schedule: schedule._id, status: 'approved' }),
  ]);

  const grossFarePkr = bookings.reduce((s, b) => s + (b.totalPkr || 0), 0);
  const addaCommissionPkr = schedule.addaCommissionPkr || 0;
  const driverExpensesPkr = expenses.reduce((s, e) => s + (e.amountPkr || 0), 0);
  const netDriverPayoutPkr = grossFarePkr - addaCommissionPkr - driverExpensesPkr;

  const settlement = await TripSettlement.findOneAndUpdate(
    { schedule: schedule._id },
    {
      $set: {
        adda: schedule.adda,
        stand: schedule.stand,
        driver: schedule.driver,
        settledBy: req.user._id,
        grossFarePkr,
        addaCommissionPkr,
        driverExpensesPkr,
        netDriverPayoutPkr,
        notes,
        status: 'settled',
        settledAt: new Date(),
      },
    },
    { upsert: true, new: true }
  );

  await recordActivity({
    actor: req.user,
    action: 'TRIP_SETTLED',
    addaId: schedule.adda,
    standId: schedule.stand,
    targetModel: 'TripSettlement',
    targetId: settlement._id,
    summary: `Settled trip Bari #${schedule.queueNumber} (Net payout ${netDriverPayoutPkr} PKR)`,
    realtimeEvent: 'revenue:updated',
    realtimePayload: { settlementId: settlement._id },
  });

  res.status(201).json({ success: true, data: { settlement } });
});

// 1-on-1 Authorized Messaging System
// - Super Admin <-> Manager
// - Manager <-> Monshi & Super Admin
// - Monshi <-> Driver & Manager
// - Driver <-> Monshi
function buildChatPeerFilter(user) {
  const myId = user._id;
  const addaId = user.adda?._id || user.adda || null;
  const standId = user.stand?._id || user.stand || null;

  if (isSuperAdmin(user)) {
    return { _id: { $ne: myId }, role: 'manager', isActive: true, approvalStatus: 'approved' };
  }
  if (user.role === 'manager') {
    return {
      _id: { $ne: myId },
      isActive: true,
      approvalStatus: 'approved',
      $or: [
        { role: { $in: ['super_admin', 'admin'] } },
        { adda: addaId, role: { $in: ['monshi', 'driver'] } },
      ],
    };
  }
  if (user.role === 'monshi') {
    return {
      _id: { $ne: myId },
      adda: addaId,
      isActive: true,
      approvalStatus: 'approved',
      $or: [
        { role: 'manager' },
        { role: 'driver', ...(standId ? { stand: standId } : {}) },
      ],
    };
  }
  // Driver <-> Monshi in own Adda/Stand
  return {
    _id: { $ne: myId },
    adda: addaId,
    role: 'monshi',
    isActive: true,
    approvalStatus: 'approved',
    ...(standId ? { $or: [{ stand: standId }, { stand: null }] } : {}),
  };
}

function canMessagePeer(me, peer) {
  if (!peer || !peer.isActive || peer.approvalStatus === 'pending' || peer.approvalStatus === 'rejected') return false;
  if (String(me._id) === String(peer._id)) return false;

  if (isSuperAdmin(me)) return peer.role === 'manager';
  if (isSuperAdmin(peer)) return me.role === 'manager';

  const myAdda = refId(me.adda);
  const peerAdda = refId(peer.adda);
  if (!myAdda || myAdda !== peerAdda) return false;

  if (me.role === 'manager') return ['monshi', 'driver'].includes(peer.role);
  if (me.role === 'monshi') return ['manager', 'driver'].includes(peer.role);
  if (me.role === 'driver') return peer.role === 'monshi';
  return false;
}

const listChatContacts = asyncHandler(async (req, res) => {
  const myId = req.user._id;
  const onlineIds = new Set(getOnlineUserIds());
  const peers = await User.find(buildChatPeerFilter(req.user))
    .populate('adda', 'name code')
    .populate('stand', 'name code')
    .sort({ role: 1, fullName: 1 });

  const contacts = await Promise.all(
    peers.map(async (peer) => {
      const [lastMsg, unreadCount] = await Promise.all([
        ChatMessage.findOne({
          $or: [
            { sender: myId, recipient: peer._id },
            { sender: peer._id, recipient: myId },
          ],
        })
          .sort({ createdAt: -1 })
          .lean(),
        ChatMessage.countDocuments({
          sender: peer._id,
          recipient: myId,
          isRead: false,
        }),
      ]);

      return {
        _id: peer._id,
        fullName: peer.fullName,
        role: peer.role,
        phone: peer.phone,
        email: peer.email,
        assignedVehicle: peer.assignedVehicle || '',
        licenseNumber: peer.licenseNumber || '',
        addaName: peer.adda?.name || '',
        standName: peer.stand?.name || '',
        online: onlineIds.has(String(peer._id)),
        lastMessage: lastMsg?.text || '',
        lastMessageAt: lastMsg?.createdAt || null,
        unreadCount,
      };
    })
  );

  res.json({ success: true, data: { contacts } });
});

const getChatMessages = asyncHandler(async (req, res) => {
  const myId = req.user._id;
  const peerId = req.params.peerId;
  const peer = await User.findById(peerId);
  if (!canMessagePeer(req.user, peer)) {
    throw new AppError('You are not authorized to access this conversation.', 403, 'FORBIDDEN');
  }

  await ChatMessage.updateMany({ sender: peerId, recipient: myId, isRead: false }, { $set: { isRead: true } });

  const messages = await ChatMessage.find({
    $or: [
      { sender: myId, recipient: peerId },
      { sender: peerId, recipient: myId },
    ],
  })
    .sort({ createdAt: 1 })
    .limit(150);

  res.json({ success: true, data: { messages } });
});

const sendChatMessage = asyncHandler(async (req, res) => {
  const myId = req.user._id;
  const peerId = req.params.peerId;
  const text = String(req.body.text || '').trim();
  if (!text) {
    throw new AppError('Message text is required.', 400, 'VALIDATION_ERROR');
  }

  const peer = await User.findById(peerId);
  if (!peer) {
    throw new AppError('Recipient not found.', 404, 'USER_NOT_FOUND');
  }
  if (!canMessagePeer(req.user, peer)) {
    throw new AppError('Cross-Adda or unauthorized messaging is not allowed.', 403, 'FORBIDDEN');
  }

  const convKey = [String(myId), String(peer._id)].sort().join('_');
  const message = await ChatMessage.create({
    adda: req.user.adda?._id || req.user.adda || peer.adda || null,
    stand: req.user.stand?._id || req.user.stand || peer.stand || null,
    sender: myId,
    recipient: peer._id,
    conversationKey: convKey,
    text,
  });

  await recordActivity({
    actor: req.user,
    action: 'CHAT_SENT',
    addaId: message.adda,
    standId: message.stand,
    targetModel: 'ChatMessage',
    targetId: message._id,
    summary: `Message from ${req.user.fullName} to ${peer.fullName}`,
    realtimeEvent: 'chat:message',
    realtimePayload: {
      message,
      senderId: String(myId),
      senderName: req.user.fullName,
      recipientId: String(peer._id),
    },
    notifyUsers: [peer._id],
    notificationTitle: `Message from ${req.user.fullName}`,
    notificationMessage: text.slice(0, 120),
    notificationCategory: 'system',
  });

  res.status(201).json({ success: true, data: { message } });
});

const listActivities = asyncHandler(async (req, res) => {
  const scope = buildAddaScope(req, { allowOptionalStandQuery: true });
  const logs = await ActivityLog.find(scope)
    .populate('stand', 'name code')
    .sort({ createdAt: -1 })
    .limit(60);
  res.json({ success: true, data: { activities: logs } });
});

module.exports = {
  getDashboard,
  getMonshiDashboard,
  getDriverDashboard,
  listStands,
  createStand,
  updateStand,
  toggleStandStatus,
  getStandDetails,
  listStaff,
  createStaff,
  approveStaffMember,
  assignStaffStand,
  toggleStaffActive,
  listVehicles,
  approveVehicle,
  getDriverVehicle,
  updateDriverVehicle,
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
  updateExpense,
  updateExpenseStatus,
  getRoznamcha,
  submitRoznamcha,
  verifyRoznamcha,
  listSettlements,
  settleTrip,
  listChatContacts,
  getChatMessages,
  sendChatMessage,
  listActivities,
};
