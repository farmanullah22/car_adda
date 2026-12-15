const express = require('express');
const {
  getProfile,
  updateProfile,
  addPaymentMethod,
  deleteAccount,
} = require('../controllers/userController');
const { protect } = require('../middleware/authMiddleware');
const upload = require('../middleware/uploadMiddleware');

const router = express.Router();

router.use(protect);
router.get('/profile', getProfile);
router.put('/profile', upload.single('avatar'), updateProfile);
router.post('/payment-methods', addPaymentMethod);
router.delete('/account', deleteAccount);

module.exports = router;
