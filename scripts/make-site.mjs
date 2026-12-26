// Fills site/ with the files to upload.
//   npm run dist
//   npm run site -- https://your-domain [https://where-the-zip-is-hosted/Mochi-Terminal-arm64.zip]
import { readFileSync, writeFileSync, copyFileSync, rmSync, mkdirSync } from 'node:fs';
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
// the browser demo is the app's own page with a practice shell behind it
rmSync('site/demo', { recursive:true, force:true });
mkdirSync('site/demo');
for (const f of ['node_modules/@xterm/xterm/lib/xterm.js', 'node_modules/@xterm/xterm/css/xterm.css', 'node_modules/@xterm/addon-fit/lib/addon-fit.js',
  'node_modules/@xterm/addon-webgl/lib/addon-webgl.js'])
  copyFileSync(f, `site/demo/${f.split('/').pop()}`);
copyFileSync('node_modules/@xterm/xterm/LICENSE', 'site/demo/xterm-LICENSE.txt');
copyFileSync('sounds.js', 'site/demo/sounds.js');
copyFileSync('scripts/web-shell.js', 'site/demo/web-shell.js');
let page = readFileSync('index.html', 'utf8');
const swap = (from, to) => {
  if (!page.includes(from)) throw new Error(`index.html no longer contains: ${from}`);
  page = page.replace(from, to);
};
swap('node_modules/@xterm/xterm/css/xterm.css', 'xterm.css');
swap('node_modules/@xterm/xterm/lib/xterm.js', 'xterm.js');
swap('node_modules/@xterm/addon-fit/lib/addon-fit.js', 'addon-fit.js');
swap('node_modules/@xterm/addon-webgl/lib/addon-webgl.js', 'addon-webgl.js');
swap('<script src="sounds.js"></script>', '<script src="sounds.js"></script>\n<script src="web-shell.js"></script>');
swap("mood('idle');\nterm.focus();", "mood('idle');");     // don't scroll the website to the demo on load
writeFileSync('site/demo/index.html', page);
const art = page.slice(page.indexOf('const faces'), page.indexOf('const saved'));
writeFileSync('site/assets/buddies.js', `const buddies = (() => { ${art}; return buddies; })();\n`);

console.log(`site/ is ready. The installer downloads ${url}`);
if (external) console.log(`Upload ${zip} there.`);
