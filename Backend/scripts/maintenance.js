/**
 * One-off database maintenance. Prints what it would do; add --apply to do it.
 * Take a database backup first.
 *
 *   node scripts/maintenance.js clean-player-records [--require-new-password] [--apply]
 *   node scripts/maintenance.js platform-admin <email> [--apply]
 */
require('dotenv').config();
const mongoose = require('mongoose');

const [command, ...rest] = process.argv.slice(2);
const apply = rest.includes('--apply');
const uri = process.env.MONGO_URI || process.env.MONGO_URL || process.env.DATABASE_URL;

const cleanPlayerRecords = async (db) => {
    const players = db.collection('players');
    const filter = { tempPassword: { $exists: true } };
    const newPassword = rest.includes('--require-new-password');
    console.log(`Players with the legacy field: ${await players.countDocuments(filter)}`);
    console.log(newPassword ? 'They will be signed out and asked for a new password.' : 'They stay signed in.');
    if (!apply) return;
    const update = { $unset: { tempPassword: '' } };
    if (newPassword) Object.assign(update, { $set: { mustChangePassword: true }, $inc: { tokenVersion: 1 } });
    const result = await players.updateMany(filter, update);
    console.log(`Updated: ${result.modifiedCount}`);
};

const platformAdmin = async (db) => {
    const email = `${rest.find((a) => !a.startsWith('--')) || ''}`.toLowerCase();
    const admins = db.collection('admins');
    const admin = email && (await admins.findOne({ email }));
    if (!admin) throw new Error('Give the email of an existing admin account');
    console.log(`${email} (${admin.academyName}) becomes a platform admin.`);
    if (apply) await admins.updateOne({ _id: admin._id }, { $set: { isPlatformAdmin: true } });
};

const commands = { 'clean-player-records': cleanPlayerRecords, 'platform-admin': platformAdmin };

(async () => {
    if (!commands[command]) throw new Error(`Commands: ${Object.keys(commands).join(', ')}`);
    if (!uri) throw new Error('MONGO_URI is not set');
    await mongoose.connect(uri);
    await commands[command](mongoose.connection.db);
    console.log(apply ? 'Done.' : 'Nothing was changed. Add --apply to run it.');
})()
    .catch((err) => {
        console.error(err.message);
        process.exitCode = 1;
    })
    .finally(() => mongoose.disconnect());
