const express = require('express');
const router = express.Router();
const {
    getAllUsers,
    getAcademies,
    getAcademyDetails,
    updateAcademy,
    updateAcademyStatus,
    deleteAcademy,
    resetAcademyPassword,
    deleteAcademyTeam,
    deleteUser,
    verifyUser,
} = require('../controllers/adminController');
const { protect, requirePlatformAdmin } = require('../middleware/authMiddleware');

router.use(protect, requirePlatformAdmin);

router.get('/users', getAllUsers);
router.delete('/users/:id', deleteUser);
router.put('/users/:id/verify', verifyUser);
router.get('/academies', getAcademies);
router.get('/academies/:id', getAcademyDetails);
router.put('/academies/:id', updateAcademy);
router.put('/academies/:id/status', updateAcademyStatus);
router.post('/academies/:id/reset-password', resetAcademyPassword);
router.delete('/academies/:id', deleteAcademy);
router.delete('/academies/:academyId/teams/:teamId', deleteAcademyTeam);

module.exports = router;
