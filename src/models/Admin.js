const mongoose = require('mongoose');

const adminSchema = mongoose.Schema(
    {
        username: {
            type: String,
            required: [true, 'Please add a username'],
            unique: true,
        },
        email: {
            type: String,
            required: [true, 'Please add an email'],
            unique: true,
        },
        password: {
            type: String,
            required: [true, 'Please add a password'],
        },
        // Raised when the password changes, which ends older sign-ins.
        tokenVersion: {
            type: Number,
            default: 0,
        },
        mustChangePassword: {
            type: Boolean,
            default: false,
        },
        // Platform operator. Set by hand in the database, never through the API.
        isPlatformAdmin: {
            type: Boolean,
            default: false,
        },
        resetCodeHash: { type: String, select: false },
        resetCodeExpires: { type: Date, select: false },
        resetCodeTries: { type: Number, default: 0, select: false },
        role: {
            type: String,
            default: 'admin',
        },
        academyName: {
            type: String,
            required: [true, 'Please add academy name'],
        },
        logoUrl: {
            type: String,
        },
        profileCompleted: {
            type: Boolean,
            default: true,
        },
        approvalStatus: {
            type: String,
            enum: ['pending', 'approved', 'rejected'],
            default: 'approved',
        },
        isTempBanned: {
            type: Boolean,
            default: false,
        },
        isStopped: {
            type: Boolean,
            default: false,
        },
        approvedAt: {
            type: Date,
        },
    },
    {
        timestamps: true,
    }
);

module.exports = mongoose.model('Admin', adminSchema);
