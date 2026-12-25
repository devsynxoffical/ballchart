const Admin = require('../models/Admin');
const Coach = require('../models/Coach');

const STAFF_ROLES = ['coach', 'head_coach', 'assistant_coach', 'custom'];

/**
 * Id of the academy an account belongs to. Players can be managed by the
 * academy itself or, on older records, by one of its coaches.
 */
async function resolveAcademyId(user) {
    if (!user) return null;
    if (user.role === 'admin') return user._id;
    if (STAFF_ROLES.includes(user.role)) return user.managedBy || user._id;
    if (!user.managedBy) return user._id;
    if (await Admin.exists({ _id: user.managedBy })) return user.managedBy;
    const coach = await Coach.findById(user.managedBy).select('managedBy');
    if (coach) return coach.managedBy || coach._id;
    return user.managedBy;
}

const sameId = (a, b) => !!a && !!b && `${a}` === `${b}`;

module.exports = { STAFF_ROLES, resolveAcademyId, sameId };
