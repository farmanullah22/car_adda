const express = require('express');
const { addFavorite, getFavorites, removeFavorite } = require('../controllers/favoriteController');
const { protect } = require('../middleware/authMiddleware');

const router = express.Router();

router.use(protect);
router.post('/', addFavorite);
router.get('/', getFavorites);
router.delete('/:id', removeFavorite);

module.exports = router;
