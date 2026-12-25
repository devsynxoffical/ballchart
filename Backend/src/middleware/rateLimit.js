/** In-memory counters. Fine for a single server process. */
const buckets = new Map();

setInterval(() => {
    const now = Date.now();
    for (const [key, b] of buckets) if (b.resetAt <= now) buckets.delete(key);
}, 60 * 1000).unref();

const clientIp = (req) => {
    // Set by Railway's edge. Not trusted anywhere else.
    if (process.env.RAILWAY_ENVIRONMENT_NAME || process.env.RAILWAY_ENVIRONMENT) {
        const real = req.headers['x-real-ip'];
        if (real) return `${real}`;
    }
    return req.ip;
};

const read = (key) => {
    const b = buckets.get(key);
    return b && b.resetAt > Date.now() ? b : null;
};

const add = (key, windowMs) => {
    const b = read(key) || { count: 0, resetAt: Date.now() + windowMs };
    b.count += 1;
    buckets.set(key, b);
};

const refuse = (res, next, resetAt, what) => {
    const seconds = Math.max(1, Math.ceil((resetAt - Date.now()) / 1000));
    res.set('Retry-After', String(seconds));
    res.status(429);
    const minutes = Math.ceil(seconds / 60);
    next(new Error(`Too many ${what}. Please try again in ${minutes} minute${minutes === 1 ? '' : 's'}.`));
};

/** Counts every request. */
const limitRequests = ({ name, max, windowMs, what = 'requests', by = clientIp }) => (req, res, next) => {
    const key = `${name}:${by(req)}`;
    const b = read(key);
    if (b && b.count >= max) return refuse(res, next, b.resetAt, what);
    add(key, windowMs);
    return next();
};

/** Counts only failed attempts, per account and address and per address. */
const limitFailures = ({ name, max = 10, maxPerIp = 100, windowMs = 15 * 60 * 1000, account }) => (req, res, next) => {
    const ip = clientIp(req);
    const accountKey = `${name}:${ip}:${account(req)}`;
    const ipKey = `fail-ip:${ip}`;
    const blocked = [[accountKey, max], [ipKey, maxPerIp]]
        .map(([key, limit]) => {
            const b = read(key);
            return b && b.count >= limit ? b : null;
        })
        .find(Boolean);
    if (blocked) return refuse(res, next, blocked.resetAt, 'attempts');
    res.on('finish', () => {
        if (res.statusCode === 400 || res.statusCode === 401) {
            add(accountKey, windowMs);
            add(ipKey, windowMs);
        } else if (res.statusCode < 300) {
            buckets.delete(accountKey);
        }
    });
    return next();
};

const byEmail = (req) => `${req.body?.email || ''}`.toLowerCase().trim();
const byUser = (req) => `${req.user?._id || clientIp(req)}`;

module.exports = { limitRequests, limitFailures, byEmail, byUser };
