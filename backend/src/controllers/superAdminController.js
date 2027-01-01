const Adda = require('../models/Adda');
const Stand = require('../models/Stand');
const User = require('../models/User');
const Bus = require('../models/Bus');
const Car = require('../models/Car');
const BusSchedule = require('../models/BusSchedule');
const BusBooking = require('../models/BusBooking');
const CarBooking = require('../models/CarBooking');
const TripExpense = require('../models/TripExpense');
const ActivityLog = require('../models/ActivityLog');
const ChatMessage = require('../models/ChatMessage');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');
const { recordActivity } = require('../utils/activityHelper');
const { getOnlineUserIds } = require('../realtime/socketServer');
const {
  toPktDateKey,
  toPktMonthKey,
  getDateBounds,
  isValidObjectId,
  generateAddaCode,
} = require('../utils/pkDateUtils');

function buildTimeSeries(busBookings, carBookings, expenses) {
  const paidBus = busBookings.filter((b) => b.status !== 'cancelled' && b.paymentStatus === 'paid');
  const paidCar = carBookings.filter((c) => c.status !== 'cancelled' && c.paymentStatus === 'paid');
  const approvedExp = expenses.filter((e) => e.status === 'approved');

  // 14-day daily PKT series
  const dailyMap = new Map();
  const now = new Date();
  for (let i = 13; i >= 0; i -= 1) {
    const key = toPktDateKey(new Date(now.getTime() - i * 86400000));
    dailyMap.set(key, { label: key.slice(5), dateKey: key, revenue: 0, expenses: 0, profit: 0 });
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
  const dailyRevenue = Array.from(dailyMap.values()).map((d) => ({
    ...d,
    profit: d.revenue - d.expenses,
  }));

  // 8-week series
  const weeklyMap = new Map();
  for (let w = 7; w >= 0; w -= 1) {
    const start = new Date(now.getTime() - (w * 7 + 6) * 86400000);
    const label = toPktDateKey(start).slice(5);
    weeklyMap.set(w, { label: `W-${label}`, revenue: 0, expenses: 0 });
  }
  const bucketWeek = (dt) => {
    const diffDays = Math.floor((now.getTime() - new Date(dt).getTime()) / 86400000);
    if (diffDays < 0) return 0;
    const w = Math.floor(diffDays / 7);
    return w <= 7 ? w : null;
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
  const weeklyRevenue = Array.from(weeklyMap.values());

  // 6-month series
  const monthlyMap = new Map();
  const baseDate = new Date();
  for (let m = 5; m >= 0; m -= 1) {
    const d = new Date(Date.UTC(baseDate.getUTCFullYear(), baseDate.getUTCMonth() - m, 15));
    const k = toPktMonthKey(d);
    monthlyMap.set(k, { label: k, revenue: 0, expenses: 0, profit: 0 });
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
  const monthlyRevenue = Array.from(monthlyMap.values()).map((m) => ({
    ...m,
    profit: m.revenue - m.expenses,
  }));

  // Yearly series
  const yearlyMap = new Map();
  const curYear = Number(toPktDateKey(now).slice(0, 4));
  for (let y = curYear - 2; y <= curYear; y += 1) {
    yearlyMap.set(String(y), { label: String(y), revenue: 0, expenses: 0, profit: 0 });
  }
  for (const b of paidBus) {
    const y = toPktDateKey(b.createdAt).slice(0, 4);
    if (yearlyMap.has(y)) yearlyMap.get(y).revenue += b.totalPkr || 0;
  }
  for (const c of paidCar) {
    const y = toPktDateKey(c.createdAt).slice(0, 4);
    if (yearlyMap.has(y)) yearlyMap.get(y).revenue += c.totalPkr || 0;
  }
  for (const e of approvedExp) {
    const y = toPktDateKey(e.expenseDate || e.createdAt).slice(0, 4);
    if (yearlyMap.has(y)) yearlyMap.get(y).expenses += e.amountPkr || 0;
  }
  const yearlyRevenue = Array.from(yearlyMap.values()).map((y) => ({
    ...y,
    profit: y.revenue - y.expenses,
  }));

  return { dailyRevenue, weeklyRevenue, monthlyRevenue, yearlyRevenue };
}

const getOverview = asyncHandler(async (req, res) => {
  const { dateFilter, date, startDate, endDate, addaId, standId } = req.query;
  const bounds = getDateBounds(dateFilter, date, startDate, endDate);

  const entityScope = {};
  if (addaId && isValidObjectId(addaId)) entityScope.adda = addaId;
  if (standId && isValidObjectId(standId)) entityScope.stand = standId;

  const datedBookingScope = { ...entityScope };
  if (bounds) datedBookingScope.createdAt = bounds;
  const datedExpenseScope = { ...entityScope };
  if (bounds) datedExpenseScope.createdAt = bounds;

  const [
    addas,
    stands,
    staffUsers,
    buses,
    cars,
    busBookings,
    carBookings,
    expenses,
    activities,
  ] = await Promise.all([
    Adda.find().sort({ createdAt: -1 }),
    Stand.find(entityScope.adda ? { adda: entityScope.adda } : {}).populate('adda', 'name code'),
    User.find({ role: { $in: ['manager', 'monshi', 'driver'] }, ...(entityScope.adda ? { adda: entityScope.adda } : {}) }),
    Bus.find(entityScope),
    Car.find(entityScope),
    BusBooking.find(datedBookingScope),
    CarBooking.find(datedBookingScope),
    TripExpense.find(datedExpenseScope),
    ActivityLog.find(entityScope).sort({ createdAt: -1 }).limit(15).populate('adda', 'name code').populate('stand', 'name code'),
  ]);

  const paidBus = busBookings.filter((b) => b.status !== 'cancelled' && b.paymentStatus === 'paid');
  const paidCar = carBookings.filter((c) => c.status !== 'cancelled' && c.paymentStatus === 'paid');
  const totalRevenuePkr =
    paidBus.reduce((s, b) => s + (b.totalPkr || 0), 0) +
    paidCar.reduce((s, c) => s + (c.totalPkr || 0), 0);

  const approvedExpensesPkr = expenses
    .filter((e) => e.status === 'approved')
    .reduce((s, e) => s + (e.amountPkr || 0), 0);
  const netProfitPkr = totalRevenuePkr - approvedExpensesPkr;

  const { dailyRevenue, weeklyRevenue, monthlyRevenue, yearlyRevenue } = buildTimeSeries(
    busBookings,
    carBookings,
    expenses
  );

  // Adda-wise revenue vs expenses comparison
  const addaComparison = addas.map((adda) => {
    const aid = String(adda._id);
    const aBusPaid = paidBus.filter((b) => String(b.adda) === aid);
    const aCarPaid = paidCar.filter((c) => String(c.adda) === aid);
    const aRev =
      aBusPaid.reduce((s, b) => s + (b.totalPkr || 0), 0) +
      aCarPaid.reduce((s, c) => s + (c.totalPkr || 0), 0);
    const aExp = expenses
      .filter((e) => String(e.adda) === aid && e.status === 'approved')
      .reduce((s, e) => s + (e.amountPkr || 0), 0);
    const aBookingsCount =
      busBookings.filter((b) => String(b.adda) === aid && b.status !== 'cancelled').length +
      carBookings.filter((c) => String(c.adda) === aid && c.status !== 'cancelled').length;
    const aVehicles =
      buses.filter((b) => String(b.adda) === aid && b.approvalStatus === 'approved').length +
      cars.filter((c) => String(c.adda) === aid).length;

    return {
      addaId: adda._id,
      name: adda.name,
      code: adda.code,
      city: adda.city,
      status: adda.status,
      revenuePkr: aRev,
      expensesPkr: aExp,
      netProfitPkr: aRev - aExp,
      bookingsCount: aBookingsCount,
      vehiclesCount: aVehicles,
    };
  });

  const bookingStats = {
    totalBookings:
      busBookings.filter((b) => b.status !== 'cancelled').length +
      carBookings.filter((c) => c.status !== 'cancelled').length,
    paidBusCount: paidBus.length,
    pendingBusCount: busBookings.filter((b) => b.status !== 'cancelled' && b.paymentStatus !== 'paid').length,
    cancelledCount:
      busBookings.filter((b) => b.status === 'cancelled').length +
      carBookings.filter((c) => c.status === 'cancelled').length,
    paidCarCount: paidCar.length,
  };

  res.json({
    success: true,
    data: {
      currency: 'PKR',
      kpis: {
        totalAddas: addas.length,
        activeAddas: addas.filter((a) => a.status === 'active').length,
        totalManagers: staffUsers.filter((u) => u.role === 'manager' && u.approvalStatus === 'approved').length,
        totalMonshis: staffUsers.filter((u) => u.role === 'monshi' && u.approvalStatus === 'approved').length,
        totalDrivers: staffUsers.filter((u) => u.role === 'driver' && u.approvalStatus === 'approved').length,
        pendingStaffApprovals: staffUsers.filter((u) => u.approvalStatus === 'pending').length,
        pendingVehicleApprovals: buses.filter((b) => b.approvalStatus === 'pending').length,
        totalVehicles: buses.length + cars.length,
        totalBusStands: stands.length,
        totalBookings: bookingStats.totalBookings,
        totalRevenuePkr,
        totalExpensesPkr: approvedExpensesPkr,
        netProfitPkr,
      },
      analytics: {
        dailyRevenue,
        weeklyRevenue,
        monthlyRevenue,
        yearlyRevenue,
        addaComparison,
        bookingStats,
      },
      recentActivities: activities,
    },
  });
});

const listAddas = asyncHandler(async (req, res) => {
  const { search = '', status = 'all' } = req.query;
  const filter = {};
  if (status && status !== 'all') filter.status = status;

  const [addas, stands, users, buses, cars, busBookings, carBookings, expenses] = await Promise.all([
    Adda.find(filter).sort({ createdAt: -1 }),
    Stand.find(),
    User.find({ role: { $in: ['manager', 'monshi', 'driver'] } }).select('adda role fullName approvalStatus isActive'),
    Bus.find().select('adda approvalStatus'),
    Car.find().select('adda'),
    BusBooking.find({ status: { $ne: 'cancelled' }, paymentStatus: 'paid' }).select('adda totalPkr'),
    CarBooking.find({ status: { $ne: 'cancelled' }, paymentStatus: 'paid' }).select('adda totalPkr'),
    TripExpense.find({ status: 'approved' }).select('adda amountPkr'),
  ]);

  const needle = String(search).trim().toLowerCase();
  const rows = addas
    .filter((a) => {
      if (!needle) return true;
      return [a.name, a.code, a.city, a.location, a.contactNumber].some((v) =>
        String(v || '').toLowerCase().includes(needle)
      );
    })
    .map((a) => {
      const aid = String(a._id);
      const aStaff = users.filter((u) => String(u.adda) === aid && u.approvalStatus === 'approved');
      const managers = aStaff.filter((u) => u.role === 'manager');
      const rev =
        busBookings.filter((b) => String(b.adda) === aid).reduce((s, b) => s + (b.totalPkr || 0), 0) +
        carBookings.filter((c) => String(c.adda) === aid).reduce((s, c) => s + (c.totalPkr || 0), 0);
      const exp = expenses.filter((e) => String(e.adda) === aid).reduce((s, e) => s + (e.amountPkr || 0), 0);

      return {
        ...a.toObject(),
        standsCount: stands.filter((st) => String(st.adda) === aid).length,
        managersCount: managers.length,
        managerNames: managers.map((m) => m.fullName),
        monshisCount: aStaff.filter((u) => u.role === 'monshi').length,
        driversCount: aStaff.filter((u) => u.role === 'driver').length,
        vehiclesCount: buses.filter((b) => String(b.adda) === aid).length + cars.filter((c) => String(c.adda) === aid).length,
        revenuePkr: rev,
        expensesPkr: exp,
        netProfitPkr: rev - exp,
      };
    });

  res.json({ success: true, data: { addas: rows } });
});

const createAdda = asyncHandler(async (req, res) => {
  const { name, code, location, city, contactNumber, address } = req.body;
  if (!name || !city) {
    throw new AppError('Adda name and city are required.', 400, 'VALIDATION_ERROR');
  }

  let finalCode = code ? String(code).trim().toUpperCase() : generateAddaCode(name, city);
  while (await Adda.exists({ code: finalCode })) {
    finalCode = generateAddaCode(name, city);
  }

  const adda = await Adda.create({
    name: String(name).trim(),
    code: finalCode,
    location: String(location || city).trim(),
    city: String(city).trim(),
    contactNumber: String(contactNumber || '').trim(),
    address: String(address || '').trim(),
    status: 'active',
    createdBy: req.user._id,
  });

  // Create default Main Gate stand for the new Adda so Monshis/Drivers can join right away
  const defaultStand = await Stand.create({
    adda: adda._id,
    name: `${adda.city} Main Stand`,
    code: `${finalCode}-S1`,
    location: adda.location || adda.city,
    description: `Primary departure terminal for ${adda.name}`,
    status: 'active',
    createdBy: req.user._id,
  });

  await recordActivity({
    actor: req.user,
    action: 'ADDA_CREATED',
    addaId: adda._id,
    standId: defaultStand._id,
    targetModel: 'Adda',
    targetId: adda._id,
    summary: `New Adda registered: ${adda.name} (${adda.code}) in ${adda.city}`,
    realtimeEvent: 'adda:created',
    realtimePayload: { adda },
  });

  res.status(201).json({ success: true, data: { adda, defaultStand } });
});

const updateAdda = asyncHandler(async (req, res) => {
  const { name, location, city, contactNumber, address, status } = req.body;
  const adda = await Adda.findById(req.params.id);
  if (!adda) throw new AppError('Adda not found.', 404, 'ADDA_NOT_FOUND');

  if (name !== undefined) adda.name = String(name).trim();
  if (location !== undefined) adda.location = String(location).trim();
  if (city !== undefined) adda.city = String(city).trim();
  if (contactNumber !== undefined) adda.contactNumber = String(contactNumber).trim();
  if (address !== undefined) adda.address = String(address).trim();
  if (status && ['active', 'inactive'].includes(status)) adda.status = status;

  await adda.save();

  await recordActivity({
    actor: req.user,
    action: 'ADDA_UPDATED',
    addaId: adda._id,
    targetModel: 'Adda',
    targetId: adda._id,
    summary: `Updated Adda ${adda.name} (${adda.code})`,
    realtimeEvent: 'adda:updated',
    realtimePayload: { adda },
  });

  res.json({ success: true, data: { adda } });
});

const toggleAddaStatus = asyncHandler(async (req, res) => {
  const adda = await Adda.findById(req.params.id);
  if (!adda) throw new AppError('Adda not found.', 404, 'ADDA_NOT_FOUND');
  adda.status = adda.status === 'active' ? 'inactive' : 'active';
  await adda.save();

  await recordActivity({
    actor: req.user,
    action: 'ADDA_STATUS_TOGGLED',
    addaId: adda._id,
    targetModel: 'Adda',
    targetId: adda._id,
    summary: `${adda.name} marked ${adda.status}`,
    realtimeEvent: 'adda:updated',
    realtimePayload: { adda },
  });

  res.json({ success: true, data: { adda } });
});

const getAddaDetails = asyncHandler(async (req, res) => {
  const adda = await Adda.findById(req.params.id);
  if (!adda) throw new AppError('Adda not found.', 404, 'ADDA_NOT_FOUND');

  const [staff, stands, buses, cars, busBookings, carBookings, expenses, activities, schedules] =
    await Promise.all([
      User.find({ adda: adda._id, role: { $in: ['manager', 'monshi', 'driver'] } })
        .populate('stand', 'name code')
        .sort({ createdAt: -1 }),
      Stand.find({ adda: adda._id }).sort({ createdAt: 1 }),
      Bus.find({ adda: adda._id }).populate('stand', 'name code').populate('ownerDriver', 'fullName phone'),
      Car.find({ adda: adda._id }).populate('stand', 'name code'),
      BusBooking.find({ adda: adda._id }).sort({ createdAt: -1 }).limit(100),
      CarBooking.find({ adda: adda._id }).sort({ createdAt: -1 }).limit(100),
      TripExpense.find({ adda: adda._id }).populate('driver', 'fullName').sort({ createdAt: -1 }).limit(100),
      ActivityLog.find({ adda: adda._id }).populate('stand', 'name code').sort({ createdAt: -1 }).limit(25),
      BusSchedule.find({ adda: adda._id }).sort({ queueNumber: 1 }),
    ]);

  const paidBus = busBookings.filter((b) => b.status !== 'cancelled' && b.paymentStatus === 'paid');
  const paidCar = carBookings.filter((c) => c.status !== 'cancelled' && c.paymentStatus === 'paid');
  const totalRevenuePkr =
    paidBus.reduce((s, b) => s + (b.totalPkr || 0), 0) +
    paidCar.reduce((s, c) => s + (c.totalPkr || 0), 0);
  const totalExpensesPkr = expenses
    .filter((e) => e.status === 'approved')
    .reduce((s, e) => s + (e.amountPkr || 0), 0);

  const standsWithStats = stands.map((st) => {
    const sid = String(st._id);
    const stRev =
      paidBus.filter((b) => String(b.stand) === sid).reduce((s, b) => s + (b.totalPkr || 0), 0) +
      paidCar.filter((c) => String(c.stand) === sid).reduce((s, c) => s + (c.totalPkr || 0), 0);
    const stExp = expenses
      .filter((e) => String(e.stand) === sid && e.status === 'approved')
      .reduce((s, e) => s + (e.amountPkr || 0), 0);
    return {
      ...st.toObject(),
      monshisCount: staff.filter((u) => String(u.stand?._id || u.stand) === sid && u.role === 'monshi').length,
      driversCount: staff.filter((u) => String(u.stand?._id || u.stand) === sid && u.role === 'driver').length,
      vehiclesCount: buses.filter((b) => String(b.stand?._id || b.stand) === sid).length,
      activeQueuesCount: schedules.filter((sc) => String(sc.stand) === sid && sc.status !== 'cancelled').length,
      revenuePkr: stRev,
      expensesPkr: stExp,
      netProfitPkr: stRev - stExp,
    };
  });

  const { dailyRevenue, monthlyRevenue } = buildTimeSeries(busBookings, carBookings, expenses);

  res.json({
    success: true,
    data: {
      adda,
      managers: staff.filter((u) => u.role === 'manager'),
      monshis: staff.filter((u) => u.role === 'monshi'),
      drivers: staff.filter((u) => u.role === 'driver'),
      stands: standsWithStats,
      vehicles: { buses, cars },
      financials: {
        totalBookings:
          busBookings.filter((b) => b.status !== 'cancelled').length +
          carBookings.filter((c) => c.status !== 'cancelled').length,
        totalRevenuePkr,
        totalExpensesPkr,
        netProfitPkr: totalRevenuePkr - totalExpensesPkr,
      },
      reports: { dailyRevenue, monthlyRevenue },
      recentActivities: activities,
    },
  });
});

const getStandDetails = asyncHandler(async (req, res) => {
  const stand = await Stand.findOne({ _id: req.params.standId, adda: req.params.id }).populate('adda', 'name code city');
  if (!stand) throw new AppError('Bus Stand not found for this Adda.', 404, 'STAND_NOT_FOUND');

  const [staff, buses, schedules, busBookings, carBookings, expenses, activities] = await Promise.all([
    User.find({ adda: req.params.id, stand: stand._id }).select('fullName role email phone assignedVehicle approvalStatus isActive'),
    Bus.find({ adda: req.params.id, stand: stand._id }).populate('ownerDriver', 'fullName phone'),
    BusSchedule.find({ adda: req.params.id, stand: stand._id })
      .populate('bus', 'name registrationNumber busType')
      .populate('route', 'originCity destinationCity')
      .populate('driver', 'fullName phone')
      .sort({ queueNumber: 1, departureTime: -1 })
      .limit(50),
    BusBooking.find({ adda: req.params.id, stand: stand._id }).sort({ createdAt: -1 }).limit(80),
    CarBooking.find({ adda: req.params.id, stand: stand._id }).sort({ createdAt: -1 }).limit(80),
    TripExpense.find({ adda: req.params.id, stand: stand._id }).populate('driver', 'fullName').sort({ createdAt: -1 }).limit(50),
    ActivityLog.find({ adda: req.params.id, stand: stand._id }).sort({ createdAt: -1 }).limit(20),
  ]);

  const paidBus = busBookings.filter((b) => b.status !== 'cancelled' && b.paymentStatus === 'paid');
  const paidCar = carBookings.filter((c) => c.status !== 'cancelled' && c.paymentStatus === 'paid');
  const revenuePkr =
    paidBus.reduce((s, b) => s + (b.totalPkr || 0), 0) +
    paidCar.reduce((s, c) => s + (c.totalPkr || 0), 0);
  const expensesPkr = expenses
    .filter((e) => e.status === 'approved')
    .reduce((s, e) => s + (e.amountPkr || 0), 0);

  res.json({
    success: true,
    data: {
      stand,
      monshis: staff.filter((u) => u.role === 'monshi'),
      drivers: staff.filter((u) => u.role === 'driver'),
      vehicles: buses,
      schedules,
      expenses,
      financials: {
        revenuePkr,
        expensesPkr,
        netProfitPkr: revenuePkr - expensesPkr,
        bookingsCount: busBookings.length + carBookings.length,
      },
      recentActivities: activities,
    },
  });
});

const listAllStaff = asyncHandler(async (req, res) => {
  const { addaId, standId, role, approvalStatus, search = '', page = 1, limit = 50 } = req.query;
  const filter = { role: { $in: ['manager', 'monshi', 'driver'] } };
  if (addaId && isValidObjectId(addaId)) filter.adda = addaId;
  if (standId && isValidObjectId(standId)) filter.stand = standId;
  if (role && role !== 'all') filter.role = role;
  if (approvalStatus && approvalStatus !== 'all') filter.approvalStatus = approvalStatus;

  const staff = await User.find(filter)
    .populate('adda', 'name code city')
    .populate('stand', 'name code')
    .sort({ approvalStatus: -1, createdAt: -1 });

  const needle = String(search).trim().toLowerCase();
  const filtered = staff.filter((u) => {
    if (!needle) return true;
    return [u.fullName, u.email, u.phone, u.assignedVehicle, u.adda?.name, u.adda?.code, u.stand?.name].some((v) =>
      String(v || '').toLowerCase().includes(needle)
    );
  });

  const p = Math.max(1, Number(page) || 1);
  const lim = Math.min(100, Math.max(1, Number(limit) || 50));
  const paginated = filtered.slice((p - 1) * lim, p * lim);

  res.json({
    success: true,
    data: {
      staff: paginated,
      total: filtered.length,
      page: p,
      pages: Math.ceil(filtered.length / lim) || 1,
    },
  });
});

const approveOrRejectStaff = asyncHandler(async (req, res) => {
  const { approvalStatus, rejectionReason = '', standId } = req.body;
  if (!['approved', 'rejected'].includes(approvalStatus)) {
    throw new AppError('approvalStatus must be approved or rejected.', 400, 'VALIDATION_ERROR');
  }

  const staffUser = await User.findById(req.params.id);
  if (!staffUser) throw new AppError('Staff account not found.', 404, 'USER_NOT_FOUND');

  if (standId && isValidObjectId(standId)) {
    const stand = await Stand.findOne({ _id: standId, adda: staffUser.adda });
    if (!stand) throw new AppError('Stand does not belong to user Adda.', 400, 'INVALID_STAND');
    staffUser.stand = stand._id;
  }

  staffUser.approvalStatus = approvalStatus;
  staffUser.isVerified = approvalStatus === 'approved';
  staffUser.approvedBy = req.user._id;
  staffUser.approvedAt = new Date();
  staffUser.rejectionReason = approvalStatus === 'rejected' ? String(rejectionReason).trim() : '';
  await staffUser.save();

  // If driver approved by Super Admin, also auto-approve their pending vehicle if submitted with signup
  if (staffUser.role === 'driver' && approvalStatus === 'approved') {
    await Bus.updateMany(
      { ownerDriver: staffUser._id, approvalStatus: 'pending' },
      { $set: { approvalStatus: 'approved', approvedBy: req.user._id } }
    );
  }

  await recordActivity({
    actor: req.user,
    action: approvalStatus === 'approved' ? 'STAFF_APPROVED' : 'STAFF_REJECTED',
    addaId: staffUser.adda,
    standId: staffUser.stand,
    targetModel: 'User',
    targetId: staffUser._id,
    summary: `${staffUser.fullName} (${staffUser.role}) ${approvalStatus} by Super Admin`,
    realtimeEvent: 'staff:approved',
    realtimePayload: { userId: staffUser._id, approvalStatus },
    notifyUsers: [staffUser._id],
    notificationTitle: `Account ${approvalStatus === 'approved' ? 'Approved' : 'Rejected'}`,
    notificationMessage:
      approvalStatus === 'approved'
        ? 'Your Mardan Adda staff account is approved. You can now sign in.'
        : `Your registration was rejected: ${staffUser.rejectionReason || 'Contact administrator.'}`,
    notificationCategory: 'system',
  });

  const populated = await User.findById(staffUser._id).populate('adda', 'name code').populate('stand', 'name code');
  res.json({ success: true, data: { user: populated } });
});

const toggleStaffStatus = asyncHandler(async (req, res) => {
  const user = await User.findById(req.params.id);
  if (!user) throw new AppError('Staff account not found.', 404, 'USER_NOT_FOUND');
  if (String(user._id) === String(req.user._id)) {
    throw new AppError('Cannot deactivate your own account.', 400, 'SELF_DEACTIVATE');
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
    summary: `${user.fullName} account ${user.isActive ? 'activated' : 'deactivated'}`,
    realtimeEvent: 'staff:updated',
    realtimePayload: { userId: user._id, isActive: user.isActive },
  });

  res.json({ success: true, data: { user } });
});

const listAllVehicles = asyncHandler(async (req, res) => {
  const { addaId, approvalStatus, search = '' } = req.query;
  const filter = {};
  if (addaId && isValidObjectId(addaId)) filter.adda = addaId;
  if (approvalStatus && approvalStatus !== 'all') filter.approvalStatus = approvalStatus;

  const buses = await Bus.find(filter)
    .populate('adda', 'name code')
    .populate('stand', 'name code')
    .populate('ownerDriver', 'fullName phone')
    .sort({ approvalStatus: -1, createdAt: -1 });

  const needle = String(search).trim().toLowerCase();
  const filtered = buses.filter((b) => {
    if (!needle) return true;
    return [b.name, b.registrationNumber, b.busType, b.adda?.name, b.ownerDriver?.fullName].some((v) =>
      String(v || '').toLowerCase().includes(needle)
    );
  });

  res.json({ success: true, data: { vehicles: filtered } });
});

const approveOrRejectVehicle = asyncHandler(async (req, res) => {
  const { approvalStatus, rejectionReason = '' } = req.body;
  if (!['approved', 'rejected'].includes(approvalStatus)) {
    throw new AppError('approvalStatus must be approved or rejected.', 400, 'VALIDATION_ERROR');
  }
  const bus = await Bus.findById(req.params.id);
  if (!bus) throw new AppError('Vehicle not found.', 404, 'BUS_NOT_FOUND');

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

  res.json({ success: true, data: { vehicle: bus } });
});

const listActivities = asyncHandler(async (req, res) => {
  const { addaId, standId, search = '', page = 1, limit = 40 } = req.query;
  const filter = {};
  if (addaId && isValidObjectId(addaId)) filter.adda = addaId;
  if (standId && isValidObjectId(standId)) filter.stand = standId;

  const logs = await ActivityLog.find(filter)
    .populate('adda', 'name code')
    .populate('stand', 'name code')
    .sort({ createdAt: -1 })
    .limit(200);

  const needle = String(search).trim().toLowerCase();
  const filtered = logs.filter((l) => {
    if (!needle) return true;
    return [l.action, l.summary, l.actorName, l.adda?.name, l.stand?.name].some((v) =>
      String(v || '').toLowerCase().includes(needle)
    );
  });

  const p = Math.max(1, Number(page) || 1);
  const lim = Math.min(100, Math.max(1, Number(limit) || 40));
  const paginated = filtered.slice((p - 1) * lim, p * lim);

  res.json({
    success: true,
    data: {
      activities: paginated,
      total: filtered.length,
      page: p,
      pages: Math.ceil(filtered.length / lim) || 1,
    },
  });
});

const listManagerChatContacts = asyncHandler(async (req, res) => {
  const myId = req.user._id;
  const onlineIds = new Set(getOnlineUserIds());
  const managers = await User.find({
    role: 'manager',
    isActive: true,
    approvalStatus: 'approved',
    _id: { $ne: myId },
  })
    .populate('adda', 'name code city')
    .sort({ fullName: 1 });

  const contacts = await Promise.all(
    managers.map(async (m) => {
      const [lastMsg, unreadCount] = await Promise.all([
        ChatMessage.findOne({
          $or: [
            { sender: myId, recipient: m._id },
            { sender: m._id, recipient: myId },
          ],
        })
          .sort({ createdAt: -1 })
          .lean(),
        ChatMessage.countDocuments({
          sender: m._id,
          recipient: myId,
          isRead: false,
        }),
      ]);

      return {
        _id: m._id,
        fullName: m.fullName,
        role: m.role,
        email: m.email,
        phone: m.phone,
        adda: m.adda,
        online: onlineIds.has(String(m._id)),
        lastMessage: lastMsg?.text || '',
        lastMessageAt: lastMsg?.createdAt || null,
        unreadCount,
      };
    })
  );

  res.json({ success: true, data: { contacts } });
});

module.exports = {
  getOverview,
  listAddas,
  createAdda,
  updateAdda,
  toggleAddaStatus,
  getAddaDetails,
  getStandDetails,
  listAllStaff,
  approveOrRejectStaff,
  toggleStaffStatus,
  listAllVehicles,
  approveOrRejectVehicle,
  listActivities,
  listManagerChatContacts,
};
