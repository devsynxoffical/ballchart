/**
 * Creates the demo academy, coach and player for app store review.
 *   REVIEW_PASSWORD='...' node create_review_users.js [server address]
 * The server asks the coach and player for a new password at their first
 * sign-in: do that once before handing the accounts to a reviewer.
 */
const password = process.env.REVIEW_PASSWORD;
if (!password || password.length < 10) throw new Error('Set REVIEW_PASSWORD (10 characters or more)');
const base = `${process.argv[2] || 'http://localhost:5000'}/api`;

const send = async (method, path, body, token) => {
    const res = await fetch(base + path, {
        method,
        headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
        body: body && JSON.stringify(body),
    });
    const data = await res.json();
    if (!res.ok) throw new Error(`${path}: ${data.message}`);
    return data;
};

(async () => {
    const email = 'admin.review@ballchart.com';
    const academyName = 'BallChart Review Academy';
    await send('POST', '/auth/admin/signup', { username: 'Review Admin', email, password, academyName }).catch((e) =>
        console.log(e.message)
    );
    const { token } = await send('POST', '/auth/admin/login', { email, password });
    const team = await send('POST', '/auth/team/create', { name: 'Review Team' }, token);
    await send(
        'POST',
        '/auth/staff/create',
        { username: 'Review Coach', email: 'coach.review@ballchart.com', password, role: 'coach', assignedTeamIds: [team._id] },
        token
    );
    await send(
        'POST',
        '/auth/player/create',
        { username: 'Review Player', email: 'player.review@ballchart.com', password, teamId: team._id, position: 'PG' },
        token
    );
    console.log('Review accounts are ready.');
})().catch((err) => {
    console.error(err.message);
    process.exitCode = 1;
});
