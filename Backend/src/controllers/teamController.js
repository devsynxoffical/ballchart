const asyncHandler = require('express-async-handler');
const Team = require('../models/Team');
const Coach = require('../models/Coach');
const Player = require('../models/Player');
const { academyScopeId } = require('../utils/userLookup');
const { STAFF_ROLES, resolveAcademyId, sameId } = require('../utils/academy');
const { emitToAcademy } = require('../utils/events');

const isOwner = (user) => ['admin', 'head_coach'].includes(user.role);
const may = (user, permission) =>
    isOwner(user) || (STAFF_ROLES.includes(user.role) && user.permissions?.[permission] === true);

const requireRight = (req, res, allowed) => {
    if (!allowed) {
        res.status(403);
        throw new Error('You do not have permission to manage teams');
    }
};

const findAcademyTeam = async (req, res) => {
    const team = await Team.findOne({ _id: req.params.id, managedBy: academyScopeId(req.user) });
    if (!team) {
        res.status(404);
        throw new Error('Team not found');
    }
    return team;
};

// @desc    Create a new team
// @route   POST /api/teams
// @access  Private (academy admin, staff with createTeam)
const createTeam = asyncHandler(async (req, res) => {
    requireRight(req, res, may(req.user, 'createTeam'));
    const name = `${req.body?.name || ''}`.trim();
    if (!name) {
        res.status(400);
        throw new Error('Please add a team name');
    }

    const academyId = academyScopeId(req.user);
    const team = await Team.create({
        name,
        description: req.body.description,
        headCoach: academyId,
        managedBy: academyId,
    });

    emitToAcademy(req.io, academyId, 'TEAM_CREATED', { academyId, teamId: team._id });
    res.status(201).json(team);
});

// @desc    Assign staff to team
// @route   POST /api/teams/:id/staff
// @access  Private (academy admin)
const assignStaffToTeam = asyncHandler(async (req, res) => {
    requireRight(req, res, isOwner(req.user));
    const team = await findAcademyTeam(req, res);
    const staff = await Coach.findOne({ _id: `${req.body?.staffId}`, managedBy: academyScopeId(req.user) });
    if (!staff) {
        res.status(404);
        throw new Error('Staff member not found');
    }
    if (team.coachingStaff.some((id) => sameId(id, staff._id))) {
        res.status(400);
        throw new Error('Staff already assigned to this team');
    }

    team.coachingStaff.push(staff._id);
    await team.save();
    await Coach.updateOne(
        { _id: staff._id },
        { $addToSet: { assignedTeams: `${team._id}`, assignedTeamIds: `${team._id}` } }
    );

    emitToAcademy(req.io, team.managedBy, 'STAFF_ASSIGNED_TO_TEAM', { teamId: team._id, staffId: staff._id });
    res.status(200).json(team);
});

// @desc    Add player to team
// @route   POST /api/teams/:id/players
// @access  Private (academy admin, staff with updatePlayer)
const addPlayerToTeam = asyncHandler(async (req, res) => {
    requireRight(req, res, may(req.user, 'updatePlayer'));
    const team = await findAcademyTeam(req, res);
    const player = await Player.findById(`${req.body?.playerId}`);
    if (!player || !sameId(await resolveAcademyId(player), academyScopeId(req.user))) {
        res.status(404);
        throw new Error('Player not found');
    }
    if (team.players.some((id) => sameId(id, player._id))) {
        res.status(400);
        throw new Error('Player already in team');
    }

    team.players.push(player._id);
    await team.save();

    emitToAcademy(req.io, team.managedBy, 'PLAYER_ADDED_TO_TEAM', { teamId: team._id, playerId: player._id });
    res.status(200).json(team);
});

// @desc    Remove player from team
// @route   DELETE /api/teams/:id/players/:playerId
// @access  Private (academy admin, staff with updatePlayer except assistants)
const removePlayerFromTeam = asyncHandler(async (req, res) => {
    requireRight(req, res, may(req.user, 'updatePlayer') && req.user.role !== 'assistant_coach');
    const team = await findAcademyTeam(req, res);
    team.players = team.players.filter((id) => !sameId(id, req.params.playerId));
    await team.save();

    emitToAcademy(req.io, team.managedBy, 'PLAYER_REMOVED_FROM_TEAM', {
        teamId: team._id,
        playerId: req.params.playerId,
    });
    res.status(200).json(team);
});

// @desc    Get all teams managed by head coach
// @route   GET /api/teams/managed
// @access  Private (academy admin)
const getManagedTeams = asyncHandler(async (req, res) => {
    const teams = await Team.find({ headCoach: req.user._id })
        .populate('coachingStaff', 'username email role')
        .populate('players', 'username position profileImageUrl profilePic');
    res.status(200).json(teams);
});

module.exports = {
    createTeam,
    assignStaffToTeam,
    addPlayerToTeam,
    removePlayerFromTeam,
    getManagedTeams,
};
