const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');
const {
    getEligibleContacts,
    listConversations,
    createOrGetConversation,
    getMessages,
    sendMessage,
    markRead,
    getPresence,
} = require('../controllers/messagingController');
const {
    deleteMessage,
    createReport,
    listReports,
    resolveReport,
    listBlocks,
    blockUser,
    unblockUser,
} = require('../controllers/messagingModeration');
const { limitRequests, byUser } = require('../middleware/rateLimit');

const sendLimit = limitRequests({ name: 'chat', max: 60, windowMs: 60 * 1000, what: 'messages', by: byUser });

router.get('/eligible-contacts', protect, getEligibleContacts);
router.get('/presence', protect, getPresence);
router.get('/conversations', protect, listConversations);
router.post('/conversations', protect, createOrGetConversation);
router.get('/conversations/:id/messages', protect, getMessages);
router.post('/conversations/:id/messages', protect, sendLimit, sendMessage);
router.delete('/conversations/:id/messages/:messageId', protect, deleteMessage);
router.post('/conversations/:id/read', protect, markRead);
router.get('/reports', protect, listReports);
router.post('/reports', protect, sendLimit, createReport);
router.post('/reports/:id/resolve', protect, resolveReport);
router.get('/blocks', protect, listBlocks);
router.post('/blocks', protect, blockUser);
router.delete('/blocks/:userId', protect, unblockUser);

module.exports = router;
