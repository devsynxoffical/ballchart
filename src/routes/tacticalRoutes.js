const express = require('express');
const { protect, requireStaff } = require('../middleware/authMiddleware');
const { limitRequests, byUser } = require('../middleware/rateLimit');
const { parseCommand } = require('../controllers/tacticalController');

const router = express.Router();

router.post('/parse-command', protect, requireStaff, limitRequests({ name: 'parse', max: 30, windowMs: 60 * 1000, what: 'commands', by: byUser }), parseCommand);

module.exports = router;
