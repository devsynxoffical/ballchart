/** In-memory socket presence. Fine for a single Railway replica. */

const onlineUsers = new Map(); // userId -> { academyId, sockets: Set(socketId) }

function addSocket(userId, socketId, academyId) {
    const id = `${userId || ''}`;
    if (!id || id === 'undefined') return { becameOnline: false };
    if (!onlineUsers.has(id)) onlineUsers.set(id, { academyId: `${academyId || ''}`, sockets: new Set() });
    const entry = onlineUsers.get(id);
    const becameOnline = entry.sockets.size === 0;
    entry.sockets.add(socketId);
    return { becameOnline };
}

function removeSocket(userId, socketId) {
    const id = `${userId || ''}`;
    const entry = onlineUsers.get(id);
    if (!entry) return { becameOffline: false };
    entry.sockets.delete(socketId);
    if (entry.sockets.size === 0) {
        onlineUsers.delete(id);
        return { becameOffline: true };
    }
    return { becameOffline: false };
}

function onlineUserIds(academyId) {
    const wanted = `${academyId || ''}`;
    return [...onlineUsers].filter(([, e]) => wanted && e.academyId === wanted).map(([id]) => id);
}

module.exports = { addSocket, removeSocket, onlineUserIds };
