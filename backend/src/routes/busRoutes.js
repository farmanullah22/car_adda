const express = require('express');
const {
  listBuses,
  searchBuses,
  getBusDetails,
  getBusSeats,
  addBusReview,
} = require('../controllers/busController');
const { protect } = require('../middleware/authMiddleware');

const router = express.Router();

router.get('/', listBuses);
router.get('/search', searchBuses);
router.get('/:id/seats', getBusSeats);
router.get('/:id', getBusDetails);
router.post('/:id/reviews', protect, addBusReview);

module.exports = router;
