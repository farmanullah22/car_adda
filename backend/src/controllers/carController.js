const Car = require('../models/Car');
const Review = require('../models/Review');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');
const { isCarAvailableForDates } = require('../services/carBookingService');

const listCars = asyncHandler(async (req, res) => {
  const { category, featured } = req.query;
  const filter = { isAvailable: true };
  if (category && category !== 'All') {
    filter.category = category;
  }
  if (featured === 'true') {
    filter.isFeatured = true;
  }

  const cars = await Car.find(filter).sort({ isFeatured: -1, rating: -1 });
  res.json({
    success: true,
    data: {
      cars,
      count: cars.length,
    },
  });
});

const searchCars = asyncHandler(async (req, res) => {
  const {
    city,
    pickupLocation,
    category,
    transmission,
    withDriver,
    pickupDate,
    returnDate,
    maxPricePkr,
  } = req.query;

  const filter = { isAvailable: true };
  const targetCity = city || pickupLocation;
  if (targetCity) {
    filter.city = new RegExp(targetCity.trim(), 'i');
  }
  if (category && category !== 'All') {
    filter.category = category;
  }
  if (transmission && transmission !== 'All') {
    filter.transmission = transmission;
  }
  if (withDriver === 'true') {
    filter.driverAvailable = true;
  }
  if (maxPricePkr) {
    filter.pricePerDayPkr = { $lte: Number(maxPricePkr) };
  }

  let cars = await Car.find(filter).sort({ rating: -1, pricePerDayPkr: 1 });

  if (pickupDate) {
    const availabilityResults = await Promise.all(
      cars.map(async (car) => ({
        car,
        available: await isCarAvailableForDates(car._id, pickupDate, returnDate || pickupDate),
      }))
    );
    cars = availabilityResults.filter((r) => r.available).map((r) => r.car);
  }

  res.json({
    success: true,
    data: {
      cars,
      count: cars.length,
    },
  });
});

const getCarDetails = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const { pickupDate, returnDate } = req.query;

  const car = await Car.findById(id);
  if (!car) {
    throw new AppError('Car not found.', 404, 'CAR_NOT_FOUND');
  }

  let availableForSelectedDates = car.isAvailable;
  if (pickupDate && car.isAvailable) {
    availableForSelectedDates = await isCarAvailableForDates(car._id, pickupDate, returnDate || pickupDate);
  }

  const reviews = await Review.find({ targetType: 'Car', targetId: car._id })
    .populate('user', 'fullName avatarUrl city')
    .sort({ createdAt: -1 })
    .limit(10);

  res.json({
    success: true,
    data: {
      car,
      availableForSelectedDates,
      reviews,
    },
  });
});

const addCarReview = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const { rating, title, comment } = req.body;

  const car = await Car.findById(id);
  if (!car) {
    throw new AppError('Car not found.', 404, 'CAR_NOT_FOUND');
  }

  const review = await Review.findOneAndUpdate(
    { user: req.user._id, targetType: 'Car', targetId: car._id },
    { $set: { rating: Number(rating), title: title || '', comment } },
    { upsert: true, new: true, runValidators: true }
  );

  const stats = await Review.aggregate([
    { $match: { targetType: 'Car', targetId: car._id } },
    { $group: { _id: '$targetId', avgRating: { $avg: '$rating' }, count: { $sum: 1 } } },
  ]);

  if (stats.length > 0) {
    car.rating = Number(stats[0].avgRating.toFixed(1));
    car.reviewCount = stats[0].count;
    await car.save();
  }

  res.status(201).json({
    success: true,
    data: { review },
  });
});

module.exports = {
  listCars,
  searchCars,
  getCarDetails,
  addCarReview,
};
