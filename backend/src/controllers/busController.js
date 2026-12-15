const Bus = require('../models/Bus');
const BusRoute = require('../models/BusRoute');
const BusSchedule = require('../models/BusSchedule');
const BusSeat = require('../models/BusSeat');
const Review = require('../models/Review');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');
const { ensureSeatsForSchedule } = require('../services/seatGeneratorService');
const { releaseExpiredReservations } = require('../services/bookingCleanupService');

async function attachSeatSummary(schedules) {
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
        minPricePkr: { $min: '$pricePkr' },
      },
    },
  ]);

  const countMap = new Map(counts.map((c) => [String(c._id), c]));
  return schedules.map((s) => {
    const obj = s.toObject ? s.toObject() : s;
    const summary = countMap.get(String(s._id)) || {
      totalSeats: obj.bus?.totalSeats || 0,
      availableSeats: obj.bus?.totalSeats || 0,
      minPricePkr: obj.basePricePkr,
    };
    return {
      ...obj,
      availableSeats: summary.availableSeats,
      totalSeats: summary.totalSeats,
      startingPricePkr: summary.minPricePkr || obj.basePricePkr,
    };
  });
}

const listBuses = asyncHandler(async (req, res) => {
  const { busType, featured } = req.query;
  const busFilter = { isActive: true };
  if (busType) {
    busFilter.busType = busType;
  }

  const buses = await Bus.find(busFilter).populate('company').sort({ rating: -1 });
  const busIds = buses.map((b) => b._id);

  const scheduleFilter = {
    bus: { $in: busIds },
    status: 'scheduled',
    departureTime: { $gte: new Date() },
  };
  if (featured === 'true') {
    scheduleFilter.isFeatured = true;
  }

  const schedules = await BusSchedule.find(scheduleFilter)
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route')
    .sort({ departureTime: 1 })
    .limit(20);

  const enrichedSchedules = await attachSeatSummary(schedules);
  const routes = await BusRoute.find({ isActive: true }).sort({ originCity: 1 });

  res.json({
    success: true,
    data: {
      buses,
      schedules: enrichedSchedules,
      routes,
    },
  });
});

const searchBuses = asyncHandler(async (req, res) => {
  const {
    originCity,
    destinationCity,
    date,
    passengers = 1,
    busType,
    sortBy = 'departure',
  } = req.query;

  const routeFilter = { isActive: true };
  if (originCity) {
    routeFilter.originCity = new RegExp(`^${originCity.trim()}$`, 'i');
  }
  if (destinationCity) {
    routeFilter.destinationCity = new RegExp(`^${destinationCity.trim()}$`, 'i');
  }

  const matchingRoutes = await BusRoute.find(routeFilter);
  const routeIds = matchingRoutes.map((r) => r._id);

  if (routeIds.length === 0) {
    return res.json({
      success: true,
      data: {
        schedules: [],
        count: 0,
      },
    });
  }

  const scheduleFilter = {
    route: { $in: routeIds },
    status: 'scheduled',
  };

  if (date) {
    const startOfDay = new Date(`${date}T00:00:00.000Z`);
    const endOfDay = new Date(`${date}T23:59:59.999Z`);
    if (!Number.isNaN(startOfDay.getTime())) {
      scheduleFilter.departureTime = { $gte: startOfDay, $lte: endOfDay };
    }
  } else {
    scheduleFilter.departureTime = { $gte: new Date() };
  }

  let sortOption = { departureTime: 1 };
  if (sortBy === 'price_asc') sortOption = { basePricePkr: 1 };
  if (sortBy === 'price_desc') sortOption = { basePricePkr: -1 };

  let schedules = await BusSchedule.find(scheduleFilter)
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route')
    .sort(sortOption);

  if (busType && busType !== 'All') {
    schedules = schedules.filter(
      (s) => s.bus && s.bus.busType.toLowerCase() === String(busType).toLowerCase()
    );
  }

  const enriched = await attachSeatSummary(schedules);
  const minPassengers = Math.max(1, parseInt(passengers, 10) || 1);
  const filtered = enriched.filter((s) => s.availableSeats >= minPassengers);

  res.json({
    success: true,
    data: {
      schedules: filtered,
      count: filtered.length,
    },
  });
});

const getBusDetails = asyncHandler(async (req, res) => {
  const { id } = req.params;

  // Accept either a Bus ID or a BusSchedule ID seamlessly
  let schedule = await BusSchedule.findById(id)
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route');

  let bus = schedule ? schedule.bus : await Bus.findById(id).populate('company');
  if (!bus) {
    throw new AppError('Bus not found.', 404, 'BUS_NOT_FOUND');
  }

  const upcomingSchedules = await BusSchedule.find({
    bus: bus._id,
    status: 'scheduled',
    departureTime: { $gte: new Date(Date.now() - 60 * 60 * 1000) },
  })
    .populate({ path: 'bus', populate: { path: 'company' } })
    .populate('route')
    .sort({ departureTime: 1 })
    .limit(10);

  const enrichedSchedules = await attachSeatSummary(upcomingSchedules);
  const reviews = await Review.find({ targetType: 'Bus', targetId: bus._id })
    .populate('user', 'fullName avatarUrl city')
    .sort({ createdAt: -1 })
    .limit(10);

  res.json({
    success: true,
    data: {
      bus,
      selectedSchedule: schedule ? enrichedSchedules.find((s) => String(s._id) === String(schedule._id)) || schedule : enrichedSchedules[0] || null,
      schedules: enrichedSchedules,
      reviews,
    },
  });
});

const getBusSeats = asyncHandler(async (req, res) => {
  const { id } = req.params;

  let schedule = await BusSchedule.findById(id).populate('bus').populate('route');
  if (!schedule) {
    schedule = await BusSchedule.findOne({
      bus: id,
      status: 'scheduled',
      departureTime: { $gte: new Date() },
    })
      .populate('bus')
      .populate('route')
      .sort({ departureTime: 1 });
  }

  if (!schedule) {
    throw new AppError('Bus schedule not found.', 404, 'SCHEDULE_NOT_FOUND');
  }

  await releaseExpiredReservations(schedule._id);
  await ensureSeatsForSchedule(schedule, schedule.bus);

  const seats = await BusSeat.find({ schedule: schedule._id }).sort({ deck: 1, row: 1, column: 1 });
  const availableCount = seats.filter((s) => s.status === 'available').length;

  res.json({
    success: true,
    data: {
      schedule,
      layoutType: schedule.bus.layoutType,
      busType: schedule.bus.busType,
      availableCount,
      totalCount: seats.length,
      seats,
    },
  });
});

const addBusReview = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const { rating, title, comment } = req.body;

  const bus = await Bus.findById(id);
  if (!bus) {
    throw new AppError('Bus not found.', 404, 'BUS_NOT_FOUND');
  }

  const review = await Review.findOneAndUpdate(
    { user: req.user._id, targetType: 'Bus', targetId: bus._id },
    { $set: { rating: Number(rating), title: title || '', comment } },
    { upsert: true, new: true, runValidators: true }
  );

  const stats = await Review.aggregate([
    { $match: { targetType: 'Bus', targetId: bus._id } },
    { $group: { _id: '$targetId', avgRating: { $avg: '$rating' }, count: { $sum: 1 } } },
  ]);

  if (stats.length > 0) {
    bus.rating = Number(stats[0].avgRating.toFixed(1));
    bus.reviewCount = stats[0].count;
    await bus.save();
  }

  res.status(201).json({
    success: true,
    data: { review },
  });
});

module.exports = {
  listBuses,
  searchBuses,
  getBusDetails,
  getBusSeats,
  addBusReview,
};
