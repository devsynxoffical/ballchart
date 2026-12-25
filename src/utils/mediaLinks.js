const crypto = require('crypto');
const Media = require('../models/Media');

const DAY = 24 * 60 * 60;
const MEDIA_URL = /^((?:https?:\/\/[^/?#\s]+)?\/uploads\/media\/)([a-f0-9]{24})(\.[a-z0-9]{1,5})?(?:\?([^#\s]*))?$/i;

const signature = (id, exp) =>
    crypto
        .createHmac('sha256', process.env.JWT_SECRET)
        .update(`media:${`${id}`.toLowerCase()}:${exp}`)
        .digest('hex')
        .slice(0, 40);

const signatureMatches = (id, exp, sig) => {
    const expected = Buffer.from(signature(id, exp));
    const given = Buffer.from(`${sig || ''}`);
    return expected.length === given.length && crypto.timingSafeEqual(expected, given);
};

/** Links last one to two days and stay the same within a day so images cache. */
const currentExpiry = () => (Math.floor(Date.now() / 1000 / DAY) + 2) * DAY;

const signUrl = (value, key) => {
    const m = MEDIA_URL.exec(value);
    if (!m) return value;
    const exp = currentExpiry();
    // iOS only plays audio links that carry a file extension.
    const ext = m[3] || (key === 'voiceUrl' ? '.m4a' : '');
    return `${m[1]}${m[2]}${ext}?exp=${exp}&sig=${signature(m[2], exp)}`;
};

const mapStrings = (node, fn, key) => {
    if (typeof node === 'string') return fn(node, key);
    if (Array.isArray(node)) return node.map((n) => mapStrings(n, fn, key));
    if (node && typeof node === 'object') {
        for (const k of Object.keys(node)) node[k] = mapStrings(node[k], fn, k);
    }
    return node;
};

/** Copy of [payload] with every stored media path turned into a signed link. */
const signMedia = (payload) => {
    if (payload === undefined || payload === null) return payload;
    const text = JSON.stringify(payload);
    if (!text || !text.includes('/uploads/media/')) return payload;
    return mapStrings(JSON.parse(text), signUrl);
};

const signResponses = (_req, res, next) => {
    const send = res.json.bind(res);
    res.json = (body) => send(signMedia(body));
    next();
};

/**
 * Clients send links back that they received earlier. Store the plain path, and
 * only accept media the client was given a link for or uploaded.
 */
async function cleanIncomingMedia(body, user) {
    if (!body || typeof body !== 'object') return;
    const unknown = new Set();
    mapStrings(body, (value) => {
        const m = MEDIA_URL.exec(value);
        if (!m) return value;
        const query = new URLSearchParams(m[4] || '');
        if (!signatureMatches(m[2], query.get('exp'), query.get('sig'))) unknown.add(m[2].toLowerCase());
        return `${m[1]}${m[2]}${m[3] || ''}`;
    });
    if (!unknown.size) return;
    const own = await Media.countDocuments({ _id: { $in: [...unknown] }, uploadedBy: user._id });
    if (own !== unknown.size) {
        const err = new Error('That file is not available. Please upload it again.');
        err.statusCode = 400;
        throw err;
    }
}

const requestIsSigned = (req) => {
    const exp = Number(req.query.exp);
    if (!Number.isInteger(exp) || exp < Date.now() / 1000) return false;
    return signatureMatches(req.params.id, exp, req.query.sig);
};

const mediaIdFrom = (value) => {
    const m = MEDIA_URL.exec(`${value || ''}`);
    return m ? m[2] : null;
};

module.exports = { signMedia, signResponses, cleanIncomingMedia, requestIsSigned, mediaIdFrom };
