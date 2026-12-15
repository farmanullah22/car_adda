const express = require('express');
const {
  getStats,
  createCompany,
  updateCompany,
  createBus,
  updateBus,
  createRoute,
  createSchedule,
  updateSeatStatus,
  createCar,
  updateCar,
  listAllBookings,
  listCustomers,
  listPayments,
  markPaymentSettled,
} = require('../controllers/adminController');
const { protect, requireRole } = require('../middleware/authMiddleware');
const upload = require('../middleware/uploadMiddleware');

const router = express.Router();

router.use(protect, requireRole('admin'));

router.get('/stats', getStats);
router.post('/companies', createCompany);
router.put('/companies/:id', updateCompany);
router.post('/buses', upload.array('images', 5), createBus);
router.put('/buses/:id', updateBus);
router.post('/routes', createRoute);
router.post('/schedules', createSchedule);
router.put('/seats/:seatId', updateSeatStatus);
router.post('/cars', upload.array('images', 5), createCar);
router.put('/cars/:id', updateCar);
router.get('/bookings', listAllBookings);
router.get('/customers', listCustomers);
router.get('/payments', listPayments);
router.put('/payments/:id/settle', markPaymentSettled);

module.exports = router;
