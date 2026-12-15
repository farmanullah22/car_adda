const jwt = require('jsonwebtoken');
const bcrypt = require('bcryptjs');
const env = require('../config/env');
const User = require('../models/User');
const Notification = require('../models/Notification');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');
const { generateOtpCode } = require('../utils/bookingUtils');

function signToken(user) {
  return jwt.sign({ sub: user._id.toString(), role: user.role }, env.jwtSecret, {
    expiresIn: env.jwtExpiresIn,
  });
}

function escapeRegex(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

async function findUserByIdentifier(identifier) {
  const clean = String(identifier).trim();
  const query = clean.includes('@')
    ? { email: clean.toLowerCase() }
    : { phone: new RegExp(`^${escapeRegex(clean)}$`, 'i') };
  return User.findOne(query).select('+passwordHash +otpCodeHash +otpExpiresAt +otpVerified');
}

const register = asyncHandler(async (req, res) => {
  const { fullName, email, phone, password, city } = req.body;

  const existing = await User.findOne({
    $or: [{ email: email.toLowerCase() }, { phone: phone.trim() }],
  });
  if (existing) {
    throw new AppError('An account with this email or phone number already exists.', 409, 'USER_EXISTS');
  }

  const passwordHash = await User.hashPassword(password);
  const user = await User.create({
    fullName,
    email: email.toLowerCase(),
    phone: phone.trim(),
    passwordHash,
    city: city || 'Peshawar',
    savedPaymentMethods: [
      {
        type: 'cash_counter',
        label: 'Cash at Terminal / Pickup',
        maskedIdentifier: 'Pay in PKR',
        isDefault: true,
      },
    ],
  });

  await Notification.create({
    user: user._id,
    title: 'Welcome to Car Adda Travel',
    message: 'Your account is ready. Explore sleeper buses, luxury coaches, and private cars across Pakistan.',
    category: 'system',
  });

  const token = signToken(user);
  res.status(201).json({
    success: true,
    data: {
      token,
      user,
    },
  });
});

const login = asyncHandler(async (req, res) => {
  const { identifier, password } = req.body;
  const user = await findUserByIdentifier(identifier);

  if (!user || !(await user.comparePassword(password))) {
    throw new AppError('Invalid credentials. Please check your email/phone and password.', 401, 'INVALID_CREDENTIALS');
  }

  if (!user.isActive) {
    throw new AppError('This account has been deactivated.', 403, 'ACCOUNT_DISABLED');
  }

  const token = signToken(user);
  res.json({
    success: true,
    data: {
      token,
      user: user.toJSON(),
    },
  });
});

const forgotPassword = asyncHandler(async (req, res) => {
  const { identifier } = req.body;
  const user = await findUserByIdentifier(identifier);

  if (!user) {
    throw new AppError('No account found with that email or phone number.', 404, 'USER_NOT_FOUND');
  }

  const otp = generateOtpCode();
  const otpSalt = await bcrypt.genSalt(10);
  user.otpCodeHash = await bcrypt.hash(otp, otpSalt);
  user.otpExpiresAt = new Date(Date.now() + 10 * 60 * 1000);
  user.otpVerified = false;
  await user.save();

  const responseData = {
    message: 'A 6-digit verification OTP has been generated and is valid for 10 minutes.',
    expiresInSeconds: 600,
  };

  // Expose OTP only outside production so developers/QA can test OTP flow without external SMS/SMTP keys
  if (env.nodeEnv !== 'production') {
    responseData.devOtpPreview = otp;
  }

  res.json({
    success: true,
    data: responseData,
  });
});

const verifyOtp = asyncHandler(async (req, res) => {
  const { identifier, otp } = req.body;
  const user = await findUserByIdentifier(identifier);

  if (!user || !user.otpCodeHash || !user.otpExpiresAt) {
    throw new AppError('No active OTP request found. Please request a new OTP.', 400, 'OTP_NOT_REQUESTED');
  }

  if (user.otpExpiresAt < new Date()) {
    throw new AppError('OTP has expired. Please request a new one.', 400, 'OTP_EXPIRED');
  }

  const valid = await bcrypt.compare(String(otp).trim(), user.otpCodeHash);
  if (!valid) {
    throw new AppError('Invalid OTP code.', 400, 'INVALID_OTP');
  }

  user.otpVerified = true;
  await user.save();

  res.json({
    success: true,
    data: {
      verified: true,
      message: 'OTP verified successfully. You may now reset your password.',
    },
  });
});

const resetPassword = asyncHandler(async (req, res) => {
  const { identifier, otp, newPassword } = req.body;
  const user = await findUserByIdentifier(identifier);

  if (!user || !user.otpCodeHash || !user.otpExpiresAt || user.otpExpiresAt < new Date()) {
    throw new AppError('OTP session expired or invalid. Please restart password reset.', 400, 'OTP_EXPIRED');
  }

  const valid = await bcrypt.compare(String(otp).trim(), user.otpCodeHash);
  if (!valid) {
    throw new AppError('Invalid OTP code.', 400, 'INVALID_OTP');
  }

  user.passwordHash = await User.hashPassword(newPassword);
  user.otpCodeHash = undefined;
  user.otpExpiresAt = undefined;
  user.otpVerified = false;
  await user.save();

  res.json({
    success: true,
    data: {
      message: 'Password reset successfully. Please log in with your new password.',
    },
  });
});

module.exports = {
  register,
  login,
  forgotPassword,
  verifyOtp,
  resetPassword,
};
