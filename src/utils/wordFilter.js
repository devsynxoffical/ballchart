/** Masks abusive words in chat. Extra words: CHAT_BLOCKED_WORDS, comma separated. */
const WORDS = [
    'fuck\\w*', 'motherfuck\\w*', 'shit(?:head|ty)?', 'bitch\\w*', 'cunts?', 'assholes?', 'bastards?',
    'sluts?', 'whores?', 'nigg(?:a|er)s?', 'faggots?', 'retards?', 'kys', 'kill yourself', 'dickheads?',
    'fick\\w*', 'hurensohn\\w*', 'huren?', 'schlampen?', 'fotzen?', 'wichser\\w*', 'arschl(?:o|ö)ch\\w*',
    'missgeburt\\w*', 'spast(?:i|en)?', 'nutten?', 'bring dich um',
];

const escape = (w) => w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
const extra = `${process.env.CHAT_BLOCKED_WORDS || ''}`.split(',').map((w) => w.trim()).filter(Boolean).map(escape);
const pattern = new RegExp(`(?<![\\p{L}\\p{N}])(?:${[...WORDS, ...extra].join('|')})(?![\\p{L}\\p{N}])`, 'giu');

const maskWords = (text) => `${text || ''}`.replace(pattern, (w) => w.replace(/\S/g, '*'));

module.exports = { maskWords };
