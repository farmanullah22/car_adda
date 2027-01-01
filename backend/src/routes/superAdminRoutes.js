const express = require('express');
const {
  getOverview,
  listAddas,
  createAdda,
  updateAdda,
  toggleAddaStatus,
  getAddaDetails,
  getStandDetails,
  listAllStaff,
  approveOrRejectStaff,
  toggleStaffStatus,
  listAllVehicles,
  approveOrRejectVehicle,
  listActivities,
  listManagerChatContacts,
} = require('../controllers/superAdminController');
const { protect, requireRole } = require('../middleware/authMiddleware');

const router = express.Router();

router.use(protect, requireRole('super_admin', 'admin'));

router.get('/overview', getOverview);
router.get('/addas', listAddas);
router.post('/addas', createAdda);
router.get('/addas/:id', getAddaDetails);
router.put('/addas/:id', updateAdda);
router.patch('/addas/:id/toggle', toggleAddaStatus);
router.get('/addas/:id/stands/:standId', getStandDetails);

router.get('/staff', listAllStaff);
router.patch('/staff/:id/approval', approveOrRejectStaff);
router.patch('/staff/:id/toggle', toggleStaffStatus);

router.get('/vehicles', listAllVehicles);
router.patch('/vehicles/:id/approval', approveOrRejectVehicle);

router.get('/activities', listActivities);
router.get('/chats/managers', listManagerChatContacts);

module.exports = router;
