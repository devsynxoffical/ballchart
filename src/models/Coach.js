const mongoose = require('mongoose');

const coachSchema = mongoose.Schema(
    {
        username: {
            type: String,
            required: [true, 'Please add a username'],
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
        role: {
            type: String,
            default: 'coach',
        },
        // Coach specific fields
        experienceLevel: {
            type: String,
        },
        sports: {
            type: [String],
            default: [],
        },
        achievements: {
            type: [String],
            default: [],
        },
        additionalInfo: {
            type: String,
        },
        teamName: {
            type: String,
        },
        assignedTeams: {
            type: [String], // Array of team names or IDs
            default: [],
        },
        assignedTeamIds: {
            type: [String],
            default: [],
        },
        customRoleName: {
            type: String,
        },
        profilePic: {
            type: String,
            default: '',
        },
        profileImageUrl: {
            type: String,
            default: '',
        },
        permissions: {
            type: mongoose.Schema.Types.Mixed,
            default: () => ({
                createPlayer: true,
                readPlayer: true,
                updatePlayer: true,
                deletePlayer: false,
                createTeam: false,
                manageStaff: false,
                createBattle: true,
                manageBattle: true,
                createStrategy: true,
                manageStrategy: true,
            }),
        },
        managedBy: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Admin',
        },
        profileCompleted: {
            type: Boolean,
            default: false,
        },
        isVerified: {
            type: Boolean,
            default: false,
        },
    },
    {
        timestamps: true,
    }
);

module.exports = mongoose.model('Coach', coachSchema);
