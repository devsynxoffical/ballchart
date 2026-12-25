const asyncHandler = require('express-async-handler');
const Block = require('../models/Block');
const Conversation = require('../models/Conversation');
const Media = require('../models/Media');
const Message = require('../models/Message');
const Report = require('../models/Report');
const { findUserById, academyScopeId, participantDto } = require('../utils/userLookup');
const { resolveAcademyId, sameId } = require('../utils/academy');
const { emitToUsers } = require('../utils/events');
const { mediaIdFrom } = require('../utils/mediaLinks');
const { createNotification } = require('./messagingController');

const REASONS = ['harassment', 'hate', 'sexual', 'violence', 'spam', 'other'];
const REMOVED_TEXT = 'Message removed';

const fail = (res, status, message) => {
    res.status(status);
    throw new Error(message);
};

const findAcademyMember = async (req, res, id) => {
    const user = await findUserById(id);
    if (!user || !sameId(await resolveAcademyId(user), academyScopeId(req.user))) fail(res, 404, 'Person not found');
    return user;
};

async function removeMessage(io, message) {
    const files = [mediaIdFrom(message.voiceUrl), mediaIdFrom(message.fileUrl)].filter(Boolean);
    await Media.deleteMany({ _id: { $in: files } });
    message.set({
        body: REMOVED_TEXT,
        type: 'text',
        voiceUrl: undefined,
        voiceDurationMs: 0,
        fileUrl: undefined,
        fileName: undefined,
        mimeType: undefined,
        replyBody: undefined,
        removedAt: new Date(),
    });
    await message.save();
    await Message.updateMany({ replyToMessageId: message._id }, { $set: { replyBody: REMOVED_TEXT } });

    const conversation = await Conversation.findById(message.conversationId);
    if (!conversation) return;
    const last = await Message.findOne({ conversationId: conversation._id }).sort({ createdAt: -1 });
    if (last && sameId(last._id, message._id)) {
        conversation.lastMessagePreview = REMOVED_TEXT;
        await conversation.save();
    }
    emitToUsers(io, conversation.participants.map((p) => p.userId), 'MESSAGE_REMOVED', {
        conversationId: `${conversation._id}`,
        messageId: `${message._id}`,
        body: REMOVED_TEXT,
    });
}

// @route DELETE /api/messages/conversations/:id/messages/:messageId
const deleteMessage = asyncHandler(async (req, res) => {
    const message = await Message.findOne({ _id: req.params.messageId, conversationId: req.params.id });
    const conversation = message && (await Conversation.findById(message.conversationId));
    const sender = conversation && req.user.role === 'admin' ? await findUserById(message.senderId) : null;
    const isAcademyAdmin = !!sender && sameId(await resolveAcademyId(sender), req.user._id);
    if (!conversation || !(isAcademyAdmin || sameId(message.senderId, req.user._id))) {
        fail(res, 404, 'Message not found');
    }
    await removeMessage(req.io, message);
    res.json({ ok: true });
});

// @route POST /api/messages/reports
const createReport = asyncHandler(async (req, res) => {
    const { messageId, userId, reason, details } = req.body || {};
    if (!REASONS.includes(reason)) fail(res, 400, 'Please choose a reason');

    const report = { reason, details: `${details || ''}`.slice(0, 1000), reporterId: req.user._id };
    if (messageId) {
        const message = await Message.findById(`${messageId}`);
        const conversation = message && (await Conversation.findById(message.conversationId));
        if (!conversation || !conversation.participants.some((p) => sameId(p.userId, req.user._id))) {
            fail(res, 404, 'Message not found');
        }
        Object.assign(report, {
            reportedUserId: message.senderId,
            conversationId: conversation._id,
            messageId: message._id,
            messageBody: message.type === 'text' ? message.body : `[${message.type}] ${message.fileName || ''}`.trim(),
        });
    } else {
        report.reportedUserId = (await findAcademyMember(req, res, `${userId || ''}`))._id;
    }
    if (sameId(report.reportedUserId, req.user._id)) fail(res, 400, 'You cannot report yourself');

    const academyId = academyScopeId(req.user);
    const saved = await Report.create({ ...report, managedBy: academyId });
    await createNotification(req.io, {
        userId: academyId,
        title: 'Chat report',
        message: 'A chat message or person was reported. Open Messages to review it.',
        type: 'chat_report',
        managedBy: academyId,
    });
    res.status(201).json({ ok: true, id: saved._id });
});

const requireAcademyAdmin = (req, res) => {
    if (req.user.role !== 'admin') fail(res, 403, 'Only the academy admin can review reports');
};

// @route GET /api/messages/reports
const listReports = asyncHandler(async (req, res) => {
    requireAcademyAdmin(req, res);
    const reports = await Report.find({ managedBy: req.user._id, status: 'open' }).sort({ createdAt: -1 }).limit(200).lean();
    const names = new Map();
    for (const id of new Set(reports.flatMap((r) => [`${r.reporterId}`, `${r.reportedUserId}`]))) {
        names.set(id, participantDto(await findUserById(id)));
    }
    res.json(reports.map((r) => ({
        id: r._id,
        reason: r.reason,
        details: r.details,
        messageId: r.messageId,
        messageBody: r.messageBody,
        conversationId: r.conversationId,
        createdAt: r.createdAt,
        reporter: names.get(`${r.reporterId}`),
        reportedUser: names.get(`${r.reportedUserId}`),
    })));
});

// @route POST /api/messages/reports/:id/resolve
const resolveReport = asyncHandler(async (req, res) => {
    requireAcademyAdmin(req, res);
    const report = await Report.findOne({ _id: req.params.id, managedBy: req.user._id });
    if (!report) fail(res, 404, 'Report not found');
    const remove = req.body?.action === 'remove';
    if (remove && report.messageId) {
        const message = await Message.findById(report.messageId);
        if (message && !message.removedAt) await removeMessage(req.io, message);
    }
    report.status = remove ? 'removed' : 'dismissed';
    report.resolvedAt = new Date();
    await report.save();
    res.json({ ok: true });
});

// @route GET /api/messages/blocks
const listBlocks = asyncHandler(async (req, res) => {
    const blocks = await Block.find({ blockerId: req.user._id }).sort({ createdAt: -1 });
    const people = await Promise.all(blocks.map((b) => findUserById(b.blockedId)));
    res.json(people.filter(Boolean).map(participantDto));
});

// @route POST /api/messages/blocks
const blockUser = asyncHandler(async (req, res) => {
    const other = await findAcademyMember(req, res, `${req.body?.userId || ''}`);
    if (sameId(other._id, req.user._id)) fail(res, 400, 'You cannot block yourself');
    const pair = { blockerId: req.user._id, blockedId: other._id };
    await Block.updateOne(pair, { $setOnInsert: pair }, { upsert: true });
    res.status(201).json({ ok: true });
});

// @route DELETE /api/messages/blocks/:userId
const unblockUser = asyncHandler(async (req, res) => {
    await Block.deleteOne({ blockerId: req.user._id, blockedId: req.params.userId });
    res.json({ ok: true });
});

module.exports = { deleteMessage, createReport, listReports, resolveReport, listBlocks, blockUser, unblockUser };
