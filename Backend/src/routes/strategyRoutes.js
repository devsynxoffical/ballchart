const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');
const {
    createStrategy,
    getStrategies,
    updateStrategy,
    deleteStrategy,
    likeStrategy,
    unlikeStrategy,
    viewStrategy,
} = require('../controllers/strategyController');

router.route('/').get(protect, getStrategies).post(protect, createStrategy);
router.route('/:id').put(protect, updateStrategy).delete(protect, deleteStrategy);
router.route('/:id/like').post(protect, likeStrategy).delete(protect, unlikeStrategy);
router.post('/:id/view', protect, viewStrategy);

module.exports = router;
