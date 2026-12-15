const { body } = require('express-validator');

const registerValidator = [
  body('fullName').trim().isLength({ min: 2, max: 80 }).withMessage('Full name must be 2-80 characters'),
  body('email').isEmail().normalizeEmail().withMessage('Valid email is required'),
  body('phone')
    .trim()
    .isLength({ min: 7, max: 20 })
    .withMessage('Valid phone number is required'),
  body('password')
    .isLength({ min: 6 })
    .withMessage('Password must be at least 6 characters'),
];

const loginValidator = [
  body('identifier').trim().notEmpty().withMessage('Email or phone number is required'),
  body('password').notEmpty().withMessage('Password is required'),
];

const forgotPasswordValidator = [
  body('identifier').trim().notEmpty().withMessage('Email or phone number is required'),
];

const verifyOtpValidator = [
  body('identifier').trim().notEmpty().withMessage('Email or phone number is required'),
  body('otp').trim().isLength({ min: 6, max: 6 }).withMessage('6-digit OTP is required'),
];

const resetPasswordValidator = [
  body('identifier').trim().notEmpty().withMessage('Email or phone number is required'),
  body('otp').trim().isLength({ min: 6, max: 6 }).withMessage('6-digit OTP is required'),
  body('newPassword').isLength({ min: 6 }).withMessage('New password must be at least 6 characters'),
];

module.exports = {
  registerValidator,
  loginValidator,
  forgotPasswordValidator,
  verifyOtpValidator,
  resetPasswordValidator,
};
