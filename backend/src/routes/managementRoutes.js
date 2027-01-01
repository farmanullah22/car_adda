const express = require('express');
const {
  getDashboard,
  getMonshiDashboard,
  getDriverDashboard,
  listStands,
  createStand,
  updateStand,
  toggleStandStatus,
  getStandDetails,
  listStaff,
  createStaff,
  approveStaffMember,
  assignStaffStand,
  toggleStaffActive,
  listVehicles,
  approveVehicle,
  getDriverVehicle,
  updateDriverVehicle,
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
  updateExpense,
  updateExpenseStatus,
  getRoznamcha,
  submitRoznamcha,
  verifyRoznamcha,
  listSettlements,
  settleTrip,
  listChatContacts,
  getChatMessages,
  sendChatMessage,
  listActivities,
} = require('../controllers/managementController');
const { protect, requireRole } = require('../middleware/authMiddleware');
const upload = require('../middleware/uploadMiddleware');

const router = express.Router();

router.use(protect, requireRole('super_admin', 'manager', 'monshi', 'driver', 'admin'));

// Manager-only endpoints (within own Adda)
router.get('/dashboard', requireRole('super_admin', 'manager', 'admin'), getDashboard);
router.get('/stands', requireRole('super_admin', 'manager', 'monshi', 'admin'), listStands);
router.post('/stands', requireRole('super_admin', 'manager', 'admin'), createStand);
router.put('/stands/:id', requireRole('super_admin', 'manager', 'admin'), updateStand);
router.patch('/stands/:id/toggle', requireRole('super_admin', 'manager', 'admin'), toggleStandStatus);
router.get('/stands/:id/details', requireRole('super_admin', 'manager', 'monshi', 'admin'), getStandDetails);

router.get('/staff', requireRole('super_admin', 'manager', 'admin'), listStaff);
router.post('/staff', requireRole('super_admin', 'manager', 'admin'), createStaff);
router.patch('/staff/:id/approval', requireRole('super_admin', 'manager', 'admin'), approveStaffMember);
router.patch('/staff/:id/assign', requireRole('super_admin', 'manager', 'admin'), assignStaffStand);
router.patch('/staff/:id/toggle', requireRole('super_admin', 'manager', 'admin'), toggleStaffActive);

router.post('/buses', requireRole('super_admin', 'manager', 'admin'), createBus);
router.post('/routes', requireRole('super_admin', 'manager', 'admin'), createRoute);
router.post('/cars', requireRole('super_admin', 'manager', 'admin'), createCar);
router.patch('/vehicles/:id/approval', requireRole('super_admin', 'manager', 'admin'), approveVehicle);
router.patch('/expenses/:id/status', requireRole('super_admin', 'manager', 'admin'), updateExpenseStatus);

// Manager & Monshi operations
router.get('/monshi/dashboard', requireRole('monshi', 'manager', 'super_admin', 'admin'), getMonshiDashboard);
router.get('/fleet', requireRole('super_admin', 'manager', 'monshi', 'admin'), listFleetResources);
router.get('/vehicles', requireRole('super_admin', 'manager', 'monshi', 'admin'), listVehicles);
router.post('/schedules', requireRole('super_admin', 'manager', 'monshi', 'admin'), createSchedule);
router.get('/schedules', requireRole('super_admin', 'manager', 'monshi', 'driver', 'admin'), listSchedules);
router.get('/bookings', requireRole('super_admin', 'manager', 'monshi', 'admin'), listBookings);
router.put('/bookings/:id/settle', requireRole('super_admin', 'manager', 'monshi', 'admin'), settleCounterBooking);

// Driver & Shared schedule operations
router.patch('/schedules/:id/status', requireRole('super_admin', 'manager', 'monshi', 'driver', 'admin'), updateScheduleStatus);
router.get('/driver/dashboard', requireRole('driver', 'manager', 'super_admin', 'admin'), getDriverDashboard);
router.get('/driver/vehicle', requireRole('driver', 'manager', 'super_admin', 'admin'), getDriverVehicle);
router.put('/driver/vehicle', requireRole('driver', 'manager', 'super_admin', 'admin'), upload.single('vehiclePhoto'), updateDriverVehicle);
router.get('/driver/trips', requireRole('driver', 'manager', 'super_admin', 'admin'), getDriverTrips);
router.get('/driver/trips/:scheduleId/manifest', requireRole('driver', 'manager', 'monshi', 'super_admin', 'admin'), getTripManifest);

router.get('/expenses', requireRole('driver', 'manager', 'super_admin', 'admin'), listExpenses);
router.post('/expenses', requireRole('driver', 'manager', 'super_admin', 'admin'), upload.single('receipt'), createExpense);
router.put('/expenses/:id', requireRole('driver', 'manager', 'super_admin', 'admin'), upload.single('receipt'), updateExpense);

// Roznamcha, Settlements & Activity Feed
router.get('/roznamcha', requireRole('super_admin', 'manager', 'monshi', 'admin'), getRoznamcha);
router.post('/roznamcha', requireRole('super_admin', 'manager', 'monshi', 'admin'), submitRoznamcha);
router.patch('/roznamcha/:id/verify', requireRole('super_admin', 'manager', 'admin'), verifyRoznamcha);

router.get('/settlements', requireRole('super_admin', 'manager', 'monshi', 'driver', 'admin'), listSettlements);
router.post('/settlements', requireRole('super_admin', 'manager', 'monshi', 'admin'), settleTrip);
router.get('/activities', requireRole('super_admin', 'manager', 'monshi', 'admin'), listActivities);

// Staff 1-on-1 Chat (Strict RBAC per role & Adda)
router.get('/chats/contacts', listChatContacts);
router.get('/chats/:peerId', getChatMessages);
router.post('/chats/:peerId', sendChatMessage);

module.exports = router;
