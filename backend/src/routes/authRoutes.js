const express = require('express');
const {
  register,
  login,
  forgotPassword,
  verifyOtp,
  resetPassword,
} = require('../controllers/authController');
const {
  registerValidator,
  loginValidator,
  forgotPasswordValidator,
  verifyOtpValidator,
  resetPasswordValidator,
} = require('../validators/authValidators');
const validateRequest = require('../validators/validateRequest');
const { authLimiter } = require('../middleware/rateLimiters');

const router = express.Router();

router.post('/register', authLimiter, registerValidator, validateRequest, register);
router.post('/login', authLimiter, loginValidator, validateRequest, login);
router.post('/forgot-password', authLimiter, forgotPasswordValidator, validateRequest, forgotPassword);
router.post('/verify-otp', authLimiter, verifyOtpValidator, validateRequest, verifyOtp);
router.post('/reset-password', authLimiter, resetPasswordValidator, validateRequest, resetPassword);

module.exports = router;
