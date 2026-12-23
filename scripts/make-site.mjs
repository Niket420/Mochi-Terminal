// Fills site/ with the files to upload.
//   npm run dist
//   npm run site -- https://your-domain [https://where-the-zip-is-hosted/Mochi-Terminal-arm64.zip]
import { readFileSync, writeFileSync, copyFileSync, rmSync } from 'node:fs';
import { createHash } from 'node:crypto';

const [site, external] = process.argv.slice(2);
const valid = u => /^https?:\/\/[\w.~:\/?=&%+-]+$/.test(u);
if (!site || !valid(site) || (external && !valid(external))) {
  console.error('Usage: npm run site -- https://your-domain [zip-url]');
  process.exit(1);
}
const name = 'Mochi-Terminal-arm64.zip';
const zip = `dist/${name}`;
const url = external ?? `${site.replace(/\/$/, '')}/${name}`;
const sha = createHash('sha256').update(readFileSync(zip)).digest('hex');

rmSync(`site/${name}`, { force:true });
if (!external) copyFileSync(zip, `site/${name}`);
writeFileSync('site/install.sh', readFileSync('scripts/install.template.sh', 'utf8').replace('__URL__', url).replace('__SHA256__', sha));
console.log(`site/ is ready. The installer downloads ${url}`);
if (external) console.log(`Upload ${zip} there.`);
