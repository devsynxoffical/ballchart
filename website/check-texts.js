// Stops a normal build while the legal pages still have [open fields].
import fs from 'node:fs';

const dir = new URL('./src/content/', import.meta.url);
const open = fs.readdirSync(dir).flatMap((file) =>
    [...fs.readFileSync(new URL(file, dir), 'utf8').matchAll(/\[[^\]]+\]/g)].map((m) => `${file}: ${m[0]}`)
);
if (open.length) {
    console.error(`Fill these in first, or use "npm run build:draft" for a preview:\n${open.join('\n')}`);
    process.exit(1);
}
