const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');
const { limitRequests, byUser } = require('../middleware/rateLimit');
const { uploadImage, uploadAudio, uploadFile } = require('../controllers/uploadController');

const uploadLimit = limitRequests({ name: 'upload', max: 60, windowMs: 10 * 60 * 1000, what: 'uploads', by: byUser });

router.post('/image', protect, uploadLimit, ...uploadImage);
router.post('/audio', protect, uploadLimit, ...uploadAudio);
router.post('/file', protect, uploadLimit, ...uploadFile);
router.post('/document', protect, uploadLimit, ...uploadFile);

module.exports = router;
