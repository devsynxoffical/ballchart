const asyncHandler = require('express-async-handler');
const Conversation = require('../models/Conversation');
const Message = require('../models/Message');
const Notification = require('../models/Notification');
const Block = require('../models/Block');
const Coach = require('../models/Coach');
const Player = require('../models/Player');
const Team = require('../models/Team');
const { findUserById, academyScopeId, participantDto } = require('../utils/userLookup');
const { onlineUserIds } = require('../utils/presence');
const { resolveAcademyId, sameId } = require('../utils/academy');
const { emitToUsers } = require('../utils/events');
const { maskWords } = require('../utils/wordFilter');

function userInConversation(conversation, userId) {
    return conversation.participants.some((p) => `${p.userId}` === `${userId}`);
}

function otherParticipant(conversation, userId) {
    return conversation.participants.find((p) => `${p.userId}` !== `${userId}`);
}

function unreadForUser(conversation, userId) {
    const read = conversation.readBy.find((r) => `${r.userId}` === `${userId}`);
    const since = read?.lastReadAt || new Date(0);
    return Message.countDocuments({
        conversationId: conversation._id,
        senderId: { $ne: userId },
        createdAt: { $gt: since },
    });
}

function addId(set, raw) {
    if (!raw) return;
    const id = `${raw._id || raw}`;
    if (id && id !== 'undefined' && id !== 'null') set.add(id);
}

/** Collect every coach + player id on a team roster. */
function collectTeamMemberIds(team) {
    const ids = new Set();
    addId(ids, team.headCoach);
    addId(ids, team.coachStaffId);
    addId(ids, team.assistantCoachStaffId);
    for (const c of team.coachingStaff || []) addId(ids, c);
    for (const p of team.players || []) addId(ids, p);
    return [...ids];
}

function userOnTeam(team, userId) {
    return collectTeamMemberIds(team).includes(`${userId}`);
}

async function conversationSummary(conversation, userId) {
    const unreadCount = await unreadForUser(conversation, userId);
    let other = null;
    // Team chats use teamName in the client — skip picking a random "other".
    if (conversation.kind !== 'team') {
        const otherRef = otherParticipant(conversation, userId);
        if (otherRef) {
            const found = await findUserById(otherRef.userId);
            if (found) other = participantDto(found);
        }
    }
    return {
        _id: conversation._id,
        id: conversation._id,
        kind: conversation.kind || 'direct',
        teamId: conversation.teamId,
        teamName: conversation.teamName,
        lastMessagePreview: conversation.lastMessagePreview || '',
        lastMessageAt: conversation.lastMessageAt,
        unreadCount,
        unread: unreadCount,
        other,
    };
}

async function emitMessageNew(io, conversation, messageDoc, skipIds = new Set()) {
    if (!io) return;
    const conversationId = `${conversation._id || conversation}`;
    const payload = {
        ...messageDoc,
        conversationId,
        _id: `${messageDoc._id}`,
        id: `${messageDoc._id}`,
        senderId: `${messageDoc.senderId}`,
        createdAt: messageDoc.createdAt instanceof Date
            ? messageDoc.createdAt.toISOString()
            : messageDoc.createdAt,
    };
    // Every connection joins its own user room when it opens.
    const userIds = (conversation.participants || [])
        .map((p) => `${p.userId}`)
        .filter((id) => !skipIds.has(id));
    emitToUsers(io, userIds, 'MESSAGE_NEW', payload);
    emitToUsers(io, userIds, 'message:new', payload);
}

async function createNotification(io, { userId, title, message, type, managedBy, relatedUserId }) {
    const n = await Notification.create({
        userId,
        title,
        message,
        type: type || 'message',
        managedBy,
        relatedUserId,
        isRead: false,
    });
    const payload = { userId: `${userId}`, notificationId: `${n._id}` };
    emitToUsers(io, [userId], 'NOTIFICATION_NEW', payload);
    emitToUsers(io, [userId], 'NOTIFICATION_CREATED', payload);
}

/**
 * The conversation if this account may use it now: current team members for a
 * team chat, two people of the same academy for a direct chat.
 */
async function findUsableConversation(user, conversationId) {
    const conversation = await Conversation.findById(conversationId);
    if (!conversation || !userInConversation(conversation, user._id)) return null;
    if (conversation.kind === 'team') {
        const team = await Team.findById(conversation.teamId);
        if (!team || !sameId(team.managedBy, academyScopeId(user))) return null;
        return user.role === 'admin' || userOnTeam(team, user._id) ? conversation : null;
    }
    const otherRef = otherParticipant(conversation, user._id);
    const other = otherRef && (await findUserById(otherRef.userId));
    if (!other || !sameId(await resolveAcademyId(other), academyScopeId(user))) return null;
    return conversation;
}

const blockedBy = async (userId) =>
    new Set((await Block.find({ blockerId: userId }).distinct('blockedId')).map(String));

const messageDto = (m) => ({
    _id: m._id,
    id: m._id,
    conversationId: `${m.conversationId}`,
    senderId: `${m.senderId}`,
    body: m.body,
    type: m.type,
    voiceUrl: m.voiceUrl,
    voiceDurationMs: m.voiceDurationMs,
    fileUrl: m.fileUrl,
    fileName: m.fileName,
    mimeType: m.mimeType,
    replyToMessageId: m.replyToMessageId ? `${m.replyToMessageId}` : undefined,
    replyBody: m.replyBody,
    replySenderId: m.replySenderId ? `${m.replySenderId}` : undefined,
    removed: !!m.removedAt,
    createdAt: m.createdAt,
});

async function buildParticipantsFromIds(ids) {
    const participants = [];
    const readBy = [];
    for (const id of ids) {
        const user = await findUserById(id);
        if (!user) continue;
        participants.push({ userId: user._id, role: user.role || 'player' });
        readBy.push({ userId: user._id, lastReadAt: new Date(0) });
    }
    return { participants, readBy };
}

/**
 * Create or refresh a whole-team conversation so production clients with
 * existing team-chat UI start seeing group threads without an app update.
 */
async function ensureTeamConversation(team, scope) {
    const memberIds = collectTeamMemberIds(team);
    if (!memberIds.length) return null;

    let conversation = await Conversation.findOne({
        kind: 'team',
        managedBy: scope,
        teamId: team._id,
    });

    const { participants, readBy } = await buildParticipantsFromIds(memberIds);
    if (!participants.length) return null;

    if (!conversation) {
        // The team's own id, so two requests at once cannot make two chats.
        try {
            return await Conversation.create({
                _id: team._id,
                kind: 'team',
                teamId: team._id,
                teamName: team.name || 'Team chat',
                managedBy: scope,
                participants,
                readBy,
                lastMessagePreview: '',
            });
        } catch (error) {
            if (error.code !== 11000) throw error;
            return Conversation.findById(team._id);
        }
    }

    conversation.teamName = team.name || conversation.teamName || 'Team chat';
    const prevRead = new Map(
        (conversation.readBy || []).map((r) => [`${r.userId}`, r.lastReadAt])
    );
    conversation.participants = participants;
    conversation.readBy = participants.map((p) => ({
        userId: p.userId,
        lastReadAt: prevRead.get(`${p.userId}`) || new Date(0),
    }));
    await conversation.save();
    return conversation;
}

async function teamsVisibleToUser(req) {
    const scope = academyScopeId(req.user);
    const uid = `${req.user._id}`;
    const role = (req.user.role || '').toLowerCase();

    if (role === 'admin') {
        return Team.find({ managedBy: scope });
    }

    const teams = await Team.find({ managedBy: scope });
    return teams.filter((t) => userOnTeam(t, uid));
}

const getEligibleContacts = asyncHandler(async (req, res) => {
    const scope = academyScopeId(req.user);
    const coaches = await Coach.find({ managedBy: scope }).select('-password');
    const teams = await Team.find({ managedBy: scope }).populate('players', 'username email role');
    const players = teams.flatMap((t) => t.players || []);
    const seen = new Set([`${req.user._id}`]);
    const out = [];
    for (const c of coaches) {
        if (seen.has(`${c._id}`)) continue;
        seen.add(`${c._id}`);
        out.push(participantDto(c));
    }
    for (const p of players) {
        if (!p || seen.has(`${p._id}`)) continue;
        seen.add(`${p._id}`);
        out.push(participantDto(p));
    }
    res.json(out);
});

const listConversations = asyncHandler(async (req, res) => {
    const scope = academyScopeId(req.user);

    // Backend-only enablement: auto-create team group chats for rosters the
    // user belongs to. Existing app UI already renders kind:"team".
    try {
        const teams = await teamsVisibleToUser(req);
        await Promise.all(teams.map((t) => ensureTeamConversation(t, scope)));
    } catch (_) {
        // Listing must still succeed if sync fails.
    }

    // Older chats of players added by a coach were filed under the coach.
    const found = await Conversation.find({
        managedBy: { $in: [scope, req.user.managedBy, req.user._id].filter(Boolean) },
        'participants.userId': req.user._id,
    }).sort({ lastMessageAt: -1, updatedAt: -1 });
    const usable = await Promise.all(found.map((c) => findUsableConversation(req.user, c._id)));
    const conversations = usable.filter(Boolean);
    const summaries = await Promise.all(conversations.map((c) => conversationSummary(c, req.user._id)));
    res.json(summaries);
});

const createOrGetConversation = asyncHandler(async (req, res) => {
    const { participantId, teamId } = req.body || {};

    // Optional: newer clients can open a specific team chat explicitly.
    if (teamId) {
        const scope = academyScopeId(req.user);
        const team = await Team.findOne({ _id: teamId, managedBy: scope });
        if (!team) {
            res.status(404);
            throw new Error('Team not found');
        }
        const role = (req.user.role || '').toLowerCase();
        if (role !== 'admin' && !userOnTeam(team, req.user._id)) {
            res.status(403);
            throw new Error('You are not on this team');
        }
        const conversation = await ensureTeamConversation(team, scope);
        if (!conversation) {
            res.status(400);
            throw new Error('Team has no members yet');
        }
        if (!userInConversation(conversation, req.user._id)) {
            res.status(403);
            throw new Error('You are not in this team chat');
        }
        return res.status(201).json(await conversationSummary(conversation, req.user._id));
    }

    if (!participantId) {
        res.status(400);
        throw new Error('participantId or teamId is required');
    }
    const other = await findUserById(`${participantId}`);
    if (!other || !sameId(await resolveAcademyId(other), academyScopeId(req.user))) {
        res.status(404);
        throw new Error('Participant not found');
    }
    const scope = academyScopeId(req.user);
    let conversation = await Conversation.findOne({
        kind: 'direct',
        'participants.userId': { $all: [req.user._id, other._id] },
        participants: { $size: 2 },
    });
    if (!conversation) {
        conversation = await Conversation.create({
            kind: 'direct',
            managedBy: scope,
            participants: [
                { userId: req.user._id, role: req.user.role },
                { userId: other._id, role: other.role },
            ],
            readBy: [
                { userId: req.user._id, lastReadAt: new Date() },
                { userId: other._id, lastReadAt: new Date(0) },
            ],
        });
    }
    res.status(201).json(await conversationSummary(conversation, req.user._id));
});

const getMessages = asyncHandler(async (req, res) => {
    const conversation = await findUsableConversation(req.user, req.params.id);
    if (!conversation) {
        res.status(404);
        throw new Error('Conversation not found');
    }
    const limit = Math.min(Math.max(parseInt(req.query.limit, 10) || 100, 1), 100);
    const blocked = await blockedBy(req.user._id);
    const filter = { conversationId: conversation._id };
    if (blocked.size && conversation.kind === 'team') filter.senderId = { $nin: [...blocked] };
    const before = `${req.query.before || ''}`;
    if (/^[a-f0-9]{24}$/i.test(before)) {
        const from = await Message.findOne({ _id: before, conversationId: conversation._id }).select('createdAt');
        if (from) {
            filter.$or = [
                { createdAt: { $lt: from.createdAt } },
                { createdAt: from.createdAt, _id: { $lt: from._id } },
            ];
        }
    } else if (before && !Number.isNaN(Date.parse(before))) {
        filter.createdAt = { $lt: new Date(before) };
    }
    // Newest page first, handed over oldest to newest.
    const newest = await Message.find(filter).sort({ createdAt: -1, _id: -1 }).limit(limit + 1);
    const hasMore = newest.length > limit;
    const messages = newest.slice(0, limit).reverse();

    const participants = [];
    for (const p of conversation.participants || []) {
        const user = await findUserById(p.userId);
        if (user) participants.push(participantDto(user));
    }

    const otherRef = otherParticipant(conversation, req.user._id);
    const otherRead = conversation.readBy.find((r) => otherRef && `${r.userId}` === `${otherRef.userId}`);
    res.json({
        messages: messages.map(messageDto),
        hasMore,
        blockedByMe: conversation.kind !== 'team' && !!otherRef && blocked.has(`${otherRef.userId}`),
        peerLastReadAt: otherRead?.lastReadAt || null,
        participants,
        kind: conversation.kind,
        teamId: conversation.teamId,
        teamName: conversation.teamName,
    });
});

const sendMessage = asyncHandler(async (req, res) => {
    const conversation = await findUsableConversation(req.user, req.params.id);
    if (!conversation) {
        res.status(404);
        throw new Error('Conversation not found');
    }
    const {
        type = 'text',
        voiceUrl,
        voiceDurationMs,
        fileUrl,
        fileName,
        mimeType,
        replyToMessageId,
    } = req.body || {};
    const body = maskWords(`${req.body?.body || ''}`.slice(0, 4000));
    if (!['text', 'voice', 'file'].includes(type) || (type === 'text' && !body.trim())) {
        res.status(400);
        throw new Error('Write a message first');
    }

    const recipients = (conversation.participants || [])
        .map((p) => `${p.userId}`)
        .filter((id) => id !== `${req.user._id}`);
    const skipIds = new Set(
        (await Block.find({ blockerId: { $in: recipients }, blockedId: req.user._id }).distinct('blockerId')).map(String)
    );
    if (conversation.kind !== 'team') {
        const mine = await blockedBy(req.user._id);
        if (skipIds.size || recipients.some((id) => mine.has(id))) {
            res.status(403);
            throw new Error('You cannot send messages in this chat');
        }
    }

    let replyBody;
    let replySenderId;
    if (replyToMessageId) {
        const replied = await Message.findOne({ _id: `${replyToMessageId}`, conversationId: conversation._id });
        if (replied) {
            replyBody = replied.body;
            replySenderId = replied.senderId;
        }
    }

    const preview = type === 'voice'
        ? '🎤 Voice message'
        : type === 'file'
            ? (fileName ? `📄 ${maskWords(fileName)}` : '📄 PDF report')
            : body;

    const message = await Message.create({
        conversationId: conversation._id,
        senderId: req.user._id,
        body: body || preview,
        type,
        voiceUrl,
        voiceDurationMs,
        fileUrl,
        fileName,
        mimeType,
        replyToMessageId,
        replyBody,
        replySenderId,
    });

    conversation.lastMessagePreview = preview;
    conversation.lastMessageAt = message.createdAt;
    await conversation.save();

    const payload = messageDto(message);

    await emitMessageNew(req.io, conversation, payload, skipIds);

    const title = conversation.kind === 'team'
        ? (conversation.teamName ? conversation.teamName : 'Team message')
        : 'New message';

    await Promise.all(
        recipients.filter((id) => !skipIds.has(id)).map((userId) =>
            createNotification(req.io, {
                userId,
                title,
                message: preview,
                type: 'message',
                managedBy: conversation.managedBy,
                relatedUserId: req.user._id,
            })
        )
    );

    res.status(201).json(payload);
});

const markRead = asyncHandler(async (req, res) => {
    const conversation = await findUsableConversation(req.user, req.params.id);
    if (!conversation) {
        res.status(404);
        throw new Error('Conversation not found');
    }
    const idx = conversation.readBy.findIndex((r) => `${r.userId}` === `${req.user._id}`);
    if (idx >= 0) {
        conversation.readBy[idx].lastReadAt = new Date();
    } else {
        conversation.readBy.push({ userId: req.user._id, lastReadAt: new Date() });
    }
    await conversation.save();

    await Notification.updateMany(
        {
            userId: req.user._id,
            isRead: false,
            type: { $in: ['message', 'chat', 'message_received'] },
        },
        { isRead: true }
    );

    const otherRef = otherParticipant(conversation, req.user._id);
    emitToUsers(req.io, conversation.participants.map((p) => p.userId), 'CONVERSATION_READ', {
        conversationId: `${conversation._id}`,
        readerUserId: `${req.user._id}`,
        lastReadAt: new Date().toISOString(),
        peerUserId: otherRef ? `${otherRef.userId}` : null,
    });
    res.json({ ok: true });
});

const getPresence = asyncHandler(async (req, res) => {
    res.json({ onlineUserIds: onlineUserIds(academyScopeId(req.user)) });
});

module.exports = {
    getEligibleContacts,
    listConversations,
    createOrGetConversation,
    getMessages,
    sendMessage,
    markRead,
    getPresence,
    findUsableConversation,
    createNotification,
};
