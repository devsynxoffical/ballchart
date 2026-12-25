const asyncHandler = require('express-async-handler');
const { userFromToken } = require('../utils/session');
const { cleanIncomingMedia } = require('../utils/mediaLinks');
const { STAFF_ROLES } = require('../utils/academy');

const protect = asyncHandler(async (req, res, next) => {
    const header = req.headers.authorization || '';
    const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
    if (!token) {
        res.status(401);
        throw new Error('Not authorized, no token');
    }
    const user = await userFromToken(token);
    if (!user) {
        res.status(401);
        throw new Error('Not authorized');
    }
    req.user = user;
    await cleanIncomingMedia(req.body, user);
    next();
});

const requireStaff = (req, res, next) => {
    if (req.user.role === 'admin' || STAFF_ROLES.includes(req.user.role)) return next();
    res.status(403);
    return next(new Error('Only academy staff can do this'));
};

/** The flag is only ever set directly in the database. */
const requirePlatformAdmin = (req, res, next) => {
    if (req.user.role === 'admin' && req.user.isPlatformAdmin === true) return next();
    res.status(403);
    return next(new Error('Not authorized'));
};

module.exports = { protect, requireStaff, requirePlatformAdmin };
