const express = require('express');
const {
  createBusBookingHandler,
  getAllBookings,
  getBusBookingById,
  cancelBusBookingHandler,
  createCarBookingHandler,
  getUserCarBookings,
  getCarBookingById,
  cancelCarBookingHandler,
} = require('../controllers/bookingController');
const { protect } = require('../middleware/authMiddleware');
const {
  createBusBookingValidator,
  createCarBookingValidator,
} = require('../validators/bookingValidators');
const validateRequest = require('../validators/validateRequest');

const router = express.Router();

router.use(protect);

router.post('/bus', createBusBookingValidator, validateRequest, createBusBookingHandler);
router.post('/car', createCarBookingValidator, validateRequest, createCarBookingHandler);
router.get('/car', getUserCarBookings);
router.get('/car/:id', getCarBookingById);
router.put('/car/:id/cancel', cancelCarBookingHandler);

router.get('/', getAllBookings);
router.get('/:id', getBusBookingById);
router.put('/:id/cancel', cancelBusBookingHandler);

module.exports = router;
