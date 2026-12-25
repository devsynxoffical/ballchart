const jwt = require('jsonwebtoken');
const Admin = require('../models/Admin');
const Coach = require('../models/Coach');
const Player = require('../models/Player');
const { STAFF_ROLES, resolveAcademyId } = require('./academy');

const modelForRole = (role) => {
    if (role === 'admin') return Admin;
    if (STAFF_ROLES.includes(role)) return Coach;
    if (role === 'player') return Player;
    return null;
};

/** `tv` ties the sign-in to the account's current password. */
const signToken = (user, role = user.role) =>
    jwt.sign({ id: user._id, role, tv: user.tokenVersion || 0 }, process.env.JWT_SECRET, {
        expiresIn: '30d',
    });

/** Returns the signed-in account, or null when the token is no longer valid. */
async function userFromToken(token) {
    let decoded;
    try {
        decoded = jwt.verify(token, process.env.JWT_SECRET);
    } catch (_) {
        return null;
    }
    const Model = modelForRole(decoded.role);
    if (!Model) return null;
    const user = await Model.findById(decoded.id).select('-password');
    if (!user) return null;
    if ((user.tokenVersion || 0) !== (decoded.tv || 0)) return null;
    if (user.role === 'admin' && (user.isTempBanned || user.isStopped)) return null;
    user.academyId = await resolveAcademyId(user);
    return user;
}

module.exports = { modelForRole, signToken, userFromToken };
