const User = require('../models/User');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');

const getProfile = asyncHandler(async (req, res) => {
  res.json({
    success: true,
    data: {
      user: req.user,
    },
  });
});

const updateProfile = asyncHandler(async (req, res) => {
  const allowedFields = ['fullName', 'phone', 'city', 'cnicLast4'];
  const updates = {};

  for (const field of allowedFields) {
    if (req.body[field] !== undefined) {
      updates[field] = String(req.body[field]).trim();
    }
  }

  if (req.file) {
    updates.avatarUrl = `/uploads/${req.file.filename}`;
  }

  if (updates.phone) {
    const existingPhone = await User.findOne({
      phone: updates.phone,
      _id: { $ne: req.user._id },
    });
    if (existingPhone) {
      throw new AppError('Phone number is already used by another account.', 409, 'PHONE_IN_USE');
    }
  }

  const updatedUser = await User.findByIdAndUpdate(
    req.user._id,
    { $set: updates },
    { new: true, runValidators: true }
  );

  res.json({
    success: true,
    data: {
      user: updatedUser,
    },
  });
});

const addPaymentMethod = asyncHandler(async (req, res) => {
  const { type, label, maskedIdentifier, isDefault = false } = req.body;
  if (!['cash_counter', 'card', 'easypaisa', 'jazzcash'].includes(type)) {
    throw new AppError('Unsupported payment method type.', 400, 'INVALID_PAYMENT_METHOD');
  }

  const user = await User.findById(req.user._id);
  if (isDefault) {
    user.savedPaymentMethods.forEach((m) => {
      m.isDefault = false;
    });
  }
  user.savedPaymentMethods.push({
    type,
    label: label || type.toUpperCase(),
    maskedIdentifier: maskedIdentifier || '',
    isDefault,
  });
  await user.save();

  res.status(201).json({
    success: true,
    data: {
      savedPaymentMethods: user.savedPaymentMethods,
    },
  });
});

const deleteAccount = asyncHandler(async (req, res) => {
  await User.findByIdAndUpdate(req.user._id, {
    $set: {
      isActive: false,
      email: `deleted_${req.user._id}@deleted.local`,
      phone: `deleted_${req.user._id}`,
    },
  });

  res.json({
    success: true,
    data: {
      message: 'Your account has been deactivated and anonymized.',
    },
  });
});

module.exports = {
  getProfile,
  updateProfile,
  addPaymentMethod,
  deleteAccount,
};
