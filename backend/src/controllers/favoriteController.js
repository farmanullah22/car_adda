const Favorite = require('../models/Favorite');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');

const addFavorite = asyncHandler(async (req, res) => {
  const { targetType, targetId } = req.body;
  if (!['Bus', 'Car'].includes(targetType) || !targetId) {
    throw new AppError('Valid targetType (Bus or Car) and targetId are required.', 400, 'INVALID_FAVORITE');
  }

  const existing = await Favorite.findOne({
    user: req.user._id,
    targetType,
    targetId,
  });

  if (existing) {
    return res.json({
      success: true,
      data: { favorite: existing, alreadyExists: true },
    });
  }

  const favorite = await Favorite.create({
    user: req.user._id,
    targetType,
    targetId,
  });

  res.status(201).json({
    success: true,
    data: { favorite },
  });
});

const getFavorites = asyncHandler(async (req, res) => {
  const favorites = await Favorite.find({ user: req.user._id })
    .populate({
      path: 'targetId',
      populate: { path: 'company', strictPopulate: false },
    })
    .sort({ createdAt: -1 });

  res.json({
    success: true,
    data: { favorites },
  });
});

const removeFavorite = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const deleted = await Favorite.findOneAndDelete({
    user: req.user._id,
    $or: [{ _id: id }, { targetId: id }],
  });

  if (!deleted) {
    throw new AppError('Favorite item not found.', 404, 'FAVORITE_NOT_FOUND');
  }

  res.json({
    success: true,
    data: { message: 'Removed from favorites.' },
  });
});

module.exports = {
  addFavorite,
  getFavorites,
  removeFavorite,
};
