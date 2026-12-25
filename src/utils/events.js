const { signMedia } = require('./mediaLinks');

const academyRoom = (id) => `academy:${id}`;
const userRoom = (id) => `user:${id}`;

const emitToAcademy = (io, academyId, event, payload) => {
    if (io && academyId) io.to(academyRoom(academyId)).emit(event, signMedia(payload));
};

const emitToUsers = (io, userIds, event, payload) => {
    if (!io) return;
    const rooms = [...new Set((userIds || []).filter(Boolean).map((id) => userRoom(id)))];
    if (rooms.length) io.to(rooms).emit(event, signMedia(payload));
};

/** Ends open live connections, used when an account is removed or signed out. */
const disconnectUser = (io, userId) => {
    if (io && userId) io.in(userRoom(userId)).disconnectSockets(true);
};

module.exports = { academyRoom, userRoom, emitToAcademy, emitToUsers, disconnectUser };
