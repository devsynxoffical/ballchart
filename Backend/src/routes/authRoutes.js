const express = require('express');
const router = express.Router();
const {
    forgotAdminPassword,
    resetAdminPassword,
    loginCoach,
    loginPlayer,
    getMe,
    getProfile,
    updateProfile,
    registerAdmin,
    loginAdmin,
    createStaff,
    createPlayerByCoach,
    getStaffCredentials,
    updateStaff,
    deleteStaff,
    createTeamByAdmin,
    updateTeamByAdmin,
    deleteTeamByAdmin,
    assignTeamLeadsByAdmin,
    updatePlayerByAdmin,
    deletePlayerByAdmin,
    updateAdminProfile,
    getAdminOverview,
    getCoachDashboard,
    getPlayerDashboard,
    getPlayerById,
    deleteMyAccount,
    changePassword,
} = require('../controllers/authController');
const { protect } = require('../middleware/authMiddleware');
const { limitRequests, limitFailures, byEmail, byUser } = require('../middleware/rateLimit');

const HOUR = 60 * 60 * 1000;
const signInLimit = (name) => limitFailures({ name: `signin-${name}`, account: byEmail });
const signupLimit = limitRequests({ name: 'signup', max: 10, windowMs: HOUR, what: 'sign-ups' });
const resetLimit = limitRequests({ name: 'reset', max: 10, windowMs: HOUR, what: 'reset attempts' });
const resetEmailLimit = limitRequests({ name: 'reset-email', max: 5, windowMs: HOUR, what: 'reset attempts', by: byEmail });
const passwordLimit = limitFailures({ name: 'password', account: byUser });

// Coaches and players get their account from their academy.
const byInvitationOnly = (_req, res, next) => {
    res.status(410);
    next(new Error('Ask your academy admin to create your account'));
};

router.post('/coach/signup', byInvitationOnly);
router.post('/coach/login', signInLimit('coach'), loginCoach);
router.post('/player/signup', byInvitationOnly);
router.post('/player/login', signInLimit('player'), loginPlayer);
router.post('/admin/signup', signupLimit, registerAdmin);
router.post('/admin/login', signInLimit('admin'), loginAdmin);
router.post('/admin/forgot-password', resetLimit, resetEmailLimit, forgotAdminPassword);
router.post('/admin/reset-password', resetLimit, resetAdminPassword);
router.get('/me', protect, getMe);
router.get('/profile', protect, getProfile);
router.put('/profile', protect, updateProfile);
router.put('/change-password', protect, passwordLimit, changePassword);
router.post('/account/delete', protect, deleteMyAccount);

// Management Routes
router.post('/staff/create', protect, createStaff);
router.get('/staff/credentials', protect, getStaffCredentials);
router.put('/staff/:id', protect, updateStaff);
router.delete('/staff/:id', protect, deleteStaff);
router.post('/player/create', protect, createPlayerByCoach);
router.get('/player/:id', protect, getPlayerById);
router.put('/player/:id', protect, updatePlayerByAdmin);
router.delete('/player/:id', protect, deletePlayerByAdmin);
router.post('/team/create', protect, createTeamByAdmin);
router.put('/team/:id', protect, updateTeamByAdmin);
router.delete('/team/:id', protect, deleteTeamByAdmin);
router.put('/team/:id/leads', protect, assignTeamLeadsByAdmin);
router.put('/admin/profile', protect, passwordLimit, updateAdminProfile);
router.get('/admin/overview', protect, getAdminOverview);
router.get('/dashboard/coach', protect, getCoachDashboard);
router.get('/dashboard/player', protect, getPlayerDashboard);

module.exports = router;
