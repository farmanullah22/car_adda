const express = require('express');
const {
  listCars,
  searchCars,
  getCarDetails,
  addCarReview,
} = require('../controllers/carController');
const { protect } = require('../middleware/authMiddleware');

const router = express.Router();

router.get('/', listCars);
router.get('/search', searchCars);
router.get('/:id', getCarDetails);
router.post('/:id/reviews', protect, addCarReview);

module.exports = router;
