const express = require('express');
const dotenv = require('dotenv');
const cors = require('cors');
const connectDB = require('./config/db');
const { Server } = require('socket.io');
const http = require('http');

dotenv.config();

const app = express();
app.disable('x-powered-by');
app.set('trust proxy', 1);
const server = http.createServer(app);
const io = new Server(server, {
    cors: {
        origin: "*", // Allow all origins for now (Flutter app)
        methods: ["GET", "POST"]
    }
});

// Middleware
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));
app.use(cors());
app.use(require('./middleware/safeBody'));
app.use(require('./utils/mediaLinks').signResponses);

// Connect to Database
connectDB();

const { notFound, errorHandler } = require('./middleware/errorMiddleware');

// Make io available in req
app.use((req, res, next) => {
    req.io = io;
    next();
});

const { serveMedia } = require('./controllers/uploadController');
const presence = require('./utils/presence');
const Battle = require('./models/Battle');
const { userFromToken } = require('./utils/session');
const { academyRoom, userRoom } = require('./utils/events');
const { isStaff } = require('./utils/userLookup');
const { sameId } = require('./utils/academy');
const { findUsableConversation } = require('./controllers/messagingController');
// Persistent media (Mongo). The optional trailing `.ext` keeps URLs playable
// on iOS AVPlayer while remaining compatible with legacy extension-less URLs.
// Must be registered before static /uploads fallback.
app.get('/uploads/media/:id.:ext', serveMedia);
app.get('/uploads/media/:id', serveMedia);

app.get('/', (_req, res) => {
    res.send('BallChart Backend is running!');
});

app.get('/health', (_req, res) => {
    res.status(200).json({ ok: true, service: 'ballchart-api' });
});

app.use('/api/auth', require('./routes/authRoutes'));
app.use('/api/admin', require('./routes/adminRoutes'));
app.use('/api/battles', require('./routes/battleRoutes'));
app.use('/api/strategies', require('./routes/strategyRoutes'));
app.use('/api/teams', require('./routes/teamRoutes'));
app.use('/api/messages', require('./routes/messagingRoutes'));
app.use('/api/notifications', require('./routes/notificationRoutes'));
app.use('/api/upload', require('./routes/uploadRoutes'));
app.use('/api/player-development', require('./routes/playerDevelopmentRoutes'));
app.use('/api/tactical', require('./routes/tacticalRoutes'));

app.use(notFound);
app.use(errorHandler);

io.use(async (socket, next) => {
    try {
        const user = await userFromToken(socket.handshake.auth?.token || '');
        if (!user) return next(new Error('Unauthorized'));
        socket.user = user;
        return next();
    } catch (err) {
        return next(new Error('Unauthorized'));
    }
});

/** A malformed or refused message is ignored instead of stopping the server. */
const safely = (fn) => async (payload) => {
    try {
        await fn(payload || {});
    } catch (err) {
        if (err.name !== 'CastError') console.error('Socket event failed:', err.message);
    }
};

// Socket.io Connection
io.on('connection', (socket) => {
    const userId = `${socket.user._id}`;
    const { academyId } = socket.user;
    const canDirect = isStaff(socket.user);

    socket.join([userRoom(userId), academyRoom(academyId)]);
    if (presence.addSocket(userId, socket.id, academyId).becameOnline) {
        io.to(academyRoom(academyId)).emit('USER_ONLINE', { userId });
    }

    socket.on('join_conversation', safely(async ({ conversationId }) => {
        if (await findUsableConversation(socket.user, `${conversationId}`)) {
            socket.join(`conversation:${conversationId}`);
        }
    }));

    socket.on('leave_conversation', safely(({ conversationId }) => {
        socket.leave(`conversation:${conversationId}`);
    }));

    socket.on('typing', safely(({ conversationId, isTyping }) => {
        const room = `conversation:${conversationId}`;
        if (!socket.rooms.has(room)) return;
        socket.to(room).emit('TYPING', { conversationId: `${conversationId}`, userId, isTyping: !!isTyping });
    }));

    socket.on('join_tactical_room', safely(async ({ battleId }) => {
        const battle = await Battle.findById(`${battleId}`).select('managedBy');
        if (battle && sameId(battle.managedBy, academyId)) socket.join(`tactical:${battleId}`);
    }));

    socket.on('TACTICAL_ANIMATION_FRAME', safely((payload) => {
        const room = `tactical:${payload.battleId}`;
        if (canDirect && socket.rooms.has(room)) socket.to(room).emit('TACTICAL_ANIMATION_FRAME', payload);
    }));

    socket.on('disconnect', () => {
        if (presence.removeSocket(userId, socket.id).becameOffline) {
            io.to(academyRoom(academyId)).emit('USER_OFFLINE', { userId });
        }
    });
});

const PORT = process.env.PORT || 5000;

server.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
});
