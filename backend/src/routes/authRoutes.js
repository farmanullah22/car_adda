const express = require('express');
const {
  lookupAddaByCode,
  register,
  registerStaff,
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
const upload = require('../middleware/uploadMiddleware');

const router = express.Router();

router.get('/addas/:code/stands', lookupAddaByCode);
router.post('/register', authLimiter, registerValidator, validateRequest, register);
router.post(
  '/register-staff',
  authLimiter,
  upload.fields([
    { name: 'avatar', maxCount: 1 },
    { name: 'vehiclePhoto', maxCount: 1 },
  ]),
  registerStaff
);
router.post('/login', authLimiter, loginValidator, validateRequest, login);
router.post('/forgot-password', authLimiter, forgotPasswordValidator, validateRequest, forgotPassword);
router.post('/verify-otp', authLimiter, verifyOtpValidator, validateRequest, verifyOtp);
router.post('/reset-password', authLimiter, resetPasswordValidator, validateRequest, resetPassword);

module.exports = router;
