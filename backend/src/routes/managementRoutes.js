const express = require('express');
const {
  getDashboard,
  listStaff,
  createStaff,
  toggleStaffActive,
  listSchedules,
  createSchedule,
  updateScheduleStatus,
  listFleetResources,
  createBus,
  createRoute,
  createCar,
  listBookings,
  settleCounterBooking,
  getDriverTrips,
  getTripManifest,
  listExpenses,
  createExpense,
  updateExpenseStatus,
  getRoznamcha,
  submitRoznamcha,
  verifyRoznamcha,
  listSettlements,
  settleTrip,
} = require('../controllers/managementController');
const { protect, requireRole } = require('../middleware/authMiddleware');

const router = express.Router();

router.use(protect, requireRole('manager', 'monshi', 'driver', 'admin'));

// Manager-only endpoints
router.get('/dashboard', requireRole('manager', 'admin'), getDashboard);
router.get('/staff', requireRole('manager', 'admin'), listStaff);
router.post('/staff', requireRole('manager', 'admin'), createStaff);
router.patch('/staff/:id/toggle', requireRole('manager', 'admin'), toggleStaffActive);
router.post('/schedules', requireRole('manager', 'admin'), createSchedule);
router.post('/buses', requireRole('manager', 'admin'), createBus);
router.post('/routes', requireRole('manager', 'admin'), createRoute);
router.post('/cars', requireRole('manager', 'admin'), createCar);
router.patch('/expenses/:id/status', requireRole('manager', 'admin'), updateExpenseStatus);

// Manager & Monshi operations
router.get('/fleet', requireRole('manager', 'monshi', 'admin'), listFleetResources);
router.get('/schedules', requireRole('manager', 'monshi', 'admin'), listSchedules);
router.get('/bookings', requireRole('manager', 'monshi', 'admin'), listBookings);
router.put('/bookings/:id/settle', requireRole('manager', 'monshi', 'admin'), settleCounterBooking);

// Shared schedule status & driver operations
router.patch('/schedules/:id/status', requireRole('manager', 'monshi', 'driver', 'admin'), updateScheduleStatus);
router.get('/driver/trips', requireRole('driver', 'manager', 'admin'), getDriverTrips);
router.get('/driver/trips/:scheduleId/manifest', requireRole('driver', 'manager', 'monshi', 'admin'), getTripManifest);
router.get('/expenses', requireRole('driver', 'manager', 'admin'), listExpenses);
router.post('/expenses', requireRole('driver', 'manager', 'admin'), createExpense);

// Roznamcha (Daily Closing) & Driver Trip Settlements
router.get('/roznamcha', requireRole('manager', 'monshi', 'admin'), getRoznamcha);
router.post('/roznamcha', requireRole('manager', 'monshi', 'admin'), submitRoznamcha);
router.patch('/roznamcha/:id/verify', requireRole('manager', 'admin'), verifyRoznamcha);

router.get('/settlements', requireRole('manager', 'monshi', 'driver', 'admin'), listSettlements);
router.post('/settlements', requireRole('manager', 'monshi', 'admin'), settleTrip);

module.exports = router;
