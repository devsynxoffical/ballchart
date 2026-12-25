const Admin = require('../models/Admin');
const Coach = require('../models/Coach');
const Player = require('../models/Player');
const Team = require('../models/Team');
const Battle = require('../models/Battle');
const Strategy = require('../models/Strategy');
const Conversation = require('../models/Conversation');
const Message = require('../models/Message');
const Notification = require('../models/Notification');
const Media = require('../models/Media');
const PeriodReport = require('../models/PeriodReport');
const TrainingAssignment = require('../models/TrainingAssignment');
const DevelopmentCatalog = require('../models/DevelopmentCatalog');
const Report = require('../models/Report');
const Block = require('../models/Block');
const { resolveAcademyId } = require('./academy');
const { mediaIdFrom } = require('./mediaLinks');

/** Chat history, notifications, chat reports and game entries of these accounts. */
async function deletePersonalData(userIds) {
    if (!userIds.length) return;
    const ids = { $in: userIds };

    const direct = await Conversation.find({ kind: 'direct', 'participants.userId': ids }).distinct('_id');
    const chat = { $or: [{ senderId: ids }, { conversationId: { $in: direct } }] };
    const files = await Message.find(chat).select('voiceUrl fileUrl').lean();
    const fileIds = files.flatMap((m) => [mediaIdFrom(m.voiceUrl), mediaIdFrom(m.fileUrl)]).filter(Boolean);
    await Media.deleteMany({ _id: { $in: fileIds } });
    // Replies quote the original text.
    await Message.updateMany({ replySenderId: ids }, { $set: { replyBody: '' }, $unset: { replySenderId: 1 } });

    const groups = await Message.find({ senderId: ids, conversationId: { $nin: direct } }).distinct('conversationId');
    await Message.deleteMany(chat);
    await Conversation.deleteMany({ _id: { $in: direct } });
    await Conversation.updateMany(
        { 'participants.userId': ids },
        { $pull: { participants: { userId: ids }, readBy: { userId: ids } } }
    );
    for (const conversationId of groups) {
        const last = await Message.findOne({ conversationId }).sort({ createdAt: -1 });
        await Conversation.updateOne({ _id: conversationId }, { $set: { lastMessagePreview: last?.body || '' } });
    }

    await Promise.all([
        Notification.deleteMany({ $or: [{ userId: ids }, { relatedUserId: ids }] }),
        Report.deleteMany({ $or: [{ reporterId: ids }, { reportedUserId: ids }] }),
        Block.deleteMany({ $or: [{ blockerId: ids }, { blockedId: ids }] }),
        Battle.updateMany({ participants: ids }, { $pull: { participants: ids } }),
        Battle.updateMany({ winner: ids }, { $unset: { winner: 1 } }),
        Strategy.updateMany({ likedBy: ids }, { $pull: { likedBy: ids } }),
    ]);
}

async function deletePlayers(players) {
    const ids = players.map((p) => p._id);
    if (!ids.length) return;
    await deletePersonalData(ids);
    const pictures = players.flatMap((p) => [mediaIdFrom(p.profileImageUrl), mediaIdFrom(p.profilePic)]).filter(Boolean);
    await Promise.all([
        PeriodReport.deleteMany({ playerId: { $in: ids } }),
        TrainingAssignment.deleteMany({ playerId: { $in: ids } }),
        Media.deleteMany({ $or: [{ uploadedBy: { $in: ids } }, { _id: { $in: pictures } }] }),
        Team.updateMany({ players: { $in: ids } }, { $pull: { players: { $in: ids } } }),
    ]);
    await Player.deleteMany({ _id: { $in: ids } });
}

/** Games and plays a coach made stay with the academy, without the coach's name. */
async function deleteStaffMember(staff) {
    const academyId = await resolveAcademyId(staff);
    await deletePersonalData([staff._id]);
    const pictures = [mediaIdFrom(staff.profilePic), mediaIdFrom(staff.profileImageUrl)].filter(Boolean);
    await Promise.all([
        Media.deleteMany({ _id: { $in: pictures } }),
        Media.updateMany({ uploadedBy: staff._id }, { $set: { uploadedBy: null } }),
        Team.updateMany({ coachingStaff: staff._id }, { $pull: { coachingStaff: staff._id } }),
        Team.updateMany({ coachStaffId: staff._id }, { $set: { coachStaffId: null } }),
        Team.updateMany({ assistantCoachStaffId: staff._id }, { $set: { assistantCoachStaffId: null } }),
        TrainingAssignment.updateMany({ assignedBy: staff._id }, { $unset: { assignedBy: 1 } }),
        ...(`${academyId}` !== `${staff._id}`
            ? [Player.updateMany({ managedBy: staff._id }, { $set: { managedBy: academyId } })]
            : []),
    ]);
    await Coach.deleteOne({ _id: staff._id });
}

/** Removes an academy with every team, account and record that belongs to it. */
async function deleteAcademy(academy) {
    const academyId = academy._id;
    const staff = await Coach.find({ managedBy: academyId }).select('_id');
    const staffIds = staff.map((s) => s._id);
    const players = await Player.find({ managedBy: { $in: [academyId, ...staffIds] } });
    const memberIds = [academyId, ...staffIds, ...players.map((p) => p._id)];

    await deletePlayers(players);
    await deletePersonalData([academyId, ...staffIds]);
    const conversationIds = await Conversation.find({ managedBy: academyId }).distinct('_id');
    await Message.deleteMany({ conversationId: { $in: conversationIds } });
    const owned = { managedBy: academyId };
    await Promise.all([
        Conversation.deleteMany(owned),
        Team.deleteMany(owned),
        Battle.deleteMany(owned),
        Strategy.deleteMany(owned),
        PeriodReport.deleteMany(owned),
        TrainingAssignment.deleteMany(owned),
        DevelopmentCatalog.deleteMany(owned),
        Notification.deleteMany(owned),
        Report.deleteMany(owned),
        Media.deleteMany({ uploadedBy: { $in: memberIds } }),
    ]);
    await Coach.deleteMany({ _id: { $in: staffIds } });
    await Admin.deleteOne({ _id: academyId });
    return memberIds;
}

module.exports = { deletePlayers, deleteStaffMember, deleteAcademy };
