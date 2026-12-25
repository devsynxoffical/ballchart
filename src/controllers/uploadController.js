const multer = require('multer');
const asyncHandler = require('express-async-handler');
const Media = require('../models/Media');
const { requestIsSigned } = require('../utils/mediaLinks');

// Keep files in memory so we can persist them in MongoDB (survives Railway redeploys).
const upload = multer({
    storage: multer.memoryStorage(),
    limits: { fileSize: 12 * 1024 * 1024 },
});

// iOS AVPlayer refuses extension-less URLs, so media URLs carry a hint
// derived from the uploaded content type. The route accepts an optional
// trailing extension so existing extension-less URLs keep working.
const EXT_BY_MIME = {
    'audio/mp4': '.m4a',
    'audio/m4a': '.m4a',
    'audio/x-m4a': '.m4a',
    'audio/aac': '.m4a',
    'audio/mpeg': '.mp3',
    'audio/mp3': '.mp3',
    'audio/wav': '.wav',
    'audio/x-wav': '.wav',
    'audio/wave': '.wav',
    'audio/ogg': '.ogg',
    'application/pdf': '.pdf',
    'video/mp4': '.mp4',
    'video/quicktime': '.mov',
    'video/webm': '.webm',
    'image/jpeg': '.jpg',
    'image/jpg': '.jpg',
    'image/png': '.png',
    'image/gif': '.gif',
    'image/webp': '.webp',
    'image/heic': '.heic',
    'image/heif': '.heic',
    'image/bmp': '.bmp',
};

function extensionForContentType(contentType) {
    const base = (contentType || '').split(';')[0].trim().toLowerCase();
    if (EXT_BY_MIME[base]) return EXT_BY_MIME[base];
    if (base.startsWith('image/')) return '.img';
    if (base.startsWith('audio/')) return '.m4a';
    return '';
}

const HEIC_BRANDS = ['heic', 'heix', 'hevc', 'heim', 'heis', 'mif1', 'msf1'];

/** Reads the type from the file itself. The name and type a client sends can be wrong. */
function detectType(buffer) {
    const text = (from, to) => buffer.toString('latin1', from, to);
    const hex = buffer.toString('hex', 0, 4);
    if (hex.startsWith('ffd8ff')) return 'image/jpeg';
    if (hex === '89504e47') return 'image/png';
    if (text(0, 4) === 'GIF8') return 'image/gif';
    if (text(0, 4) === 'RIFF' && text(8, 12) === 'WEBP') return 'image/webp';
    if (text(0, 4) === 'RIFF' && text(8, 12) === 'WAVE') return 'audio/wav';
    if (text(0, 2) === 'BM' && buffer.length > 26 && buffer.readUInt32LE(2) === buffer.length) return 'image/bmp';
    if (text(4, 8) === 'ftyp') return HEIC_BRANDS.includes(text(8, 12)) ? 'image/heic' : 'audio/mp4';
    if (text(0, 3) === 'ID3') return 'audio/mpeg';
    if (text(0, 4) === 'OggS') return 'audio/ogg';
    if (text(0, 4) === 'caff') return 'audio/x-caf';
    if (hex === '1a45dfa3') return 'audio/webm';
    if (buffer[0] === 0xff && (buffer[1] & 0xf6) === 0xf0) return 'audio/aac';
    if (buffer[0] === 0xff && (buffer[1] & 0xe0) === 0xe0) return 'audio/mpeg';
    if (text(0, 1024).includes('%PDF-')) return 'application/pdf';
    return null;
}

const receive = (field, allowed, message) => [
    upload.single(field),
    asyncHandler(async (req, res) => {
        if (!req.file) {
            res.status(400);
            throw new Error('No file provided');
        }
        const contentType = detectType(req.file.buffer);
        if (!contentType || !allowed.some((prefix) => contentType.startsWith(prefix))) {
            res.status(415);
            throw new Error(message);
        }
        const ext = extensionForContentType(contentType);
        const doc = await Media.create({
            contentType,
            filename: `${req.file.originalname || `upload${ext}`}`.replace(/[^\w.\- ]/g, '_').slice(-120),
            data: req.file.buffer,
            uploadedBy: req.user._id,
        });
        const url = `/uploads/media/${doc._id}${ext}`;
        res.status(201).json({ url, fileUrl: url, path: url, id: doc._id });
    }),
];

const uploadImage = receive('image', ['image/'], 'Please choose an image');
const uploadAudio = receive('audio', ['audio/'], 'Please send an audio file');
const uploadFile = receive('file', ['image/', 'audio/', 'application/pdf'], 'Only images, audio and PDF files are allowed');

/** Image and audio players do not send auth headers, so access comes from the
 *  expiring signature in the link.
 *  Supports optional trailing `.ext` (for AVPlayer) and HTTP Range so iOS
 *  streaming audio sources load reliably. */
const serveMedia = asyncHandler(async (req, res) => {
    if (!requestIsSigned(req)) {
        res.status(403);
        throw new Error('This link has expired');
    }
    const doc = await Media.findById(req.params.id).select('data contentType filename');
    if (!doc || !doc.data) {
        res.status(404);
        throw new Error('Media not found');
    }
    const buffer = doc.data;
    const known = /^(image\/(?!svg)|audio\/|video\/|application\/pdf)/.test(doc.contentType || '');
    const contentType = known ? doc.contentType : 'application/octet-stream';

    res.set('Content-Type', contentType);
    res.set('X-Content-Type-Options', 'nosniff');
    res.set('Accept-Ranges', 'bytes');
    res.set('Cache-Control', 'private, max-age=86400');
    if (doc.filename) {
        const name = doc.filename.replace(/[^\w.\- ]/g, '_');
        res.set('Content-Disposition', `${known ? 'inline' : 'attachment'}; filename="${name}"`);
    }

    const range = req.headers.range;
    if (range) {
        const match = /bytes=(\d*)-(\d*)/.exec(String(range));
        let start = match && match[1] !== '' ? parseInt(match[1], 10) : NaN;
        let end = match && match[2] !== '' ? parseInt(match[2], 10) : NaN;
        const total = buffer.length;
        if (match && Number.isNaN(start)) {
            // Suffix range (last N bytes): bytes=-500
            if (Number.isNaN(end) || end <= 0) {
                res.set('Content-Range', `bytes */${total}`);
                return res.status(416).end();
            }
            start = Math.max(0, total - end);
            end = total - 1;
        } else {
            if (Number.isNaN(start) || start < 0 || start >= total) {
                res.set('Content-Range', `bytes */${total}`);
                return res.status(416).end();
            }
            if (Number.isNaN(end) || end >= total) end = total - 1;
        }
        if (start > end) {
            res.set('Content-Range', `bytes */${total}`);
            return res.status(416).end();
        }
        res.status(206);
        res.set('Content-Range', `bytes ${start}-${end}/${total}`);
        res.set('Content-Length', String(end - start + 1));
        return res.send(buffer.subarray(start, end + 1));
    }

    res.set('Content-Length', String(buffer.length));
    res.send(buffer);
});

module.exports = { uploadImage, uploadAudio, uploadFile, serveMedia };
