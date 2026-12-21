// Produce a portable, self-contained copy. No server, bundler or file://
// requests for ES modules and instrument samples are needed to play it.
import { mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { extname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('.', import.meta.url));
const output = join(root, '..', 'output');
const read = file => readFileSync(join(root, file));
const source = file => read(file).toString('utf8');
const types = {
  '.png': 'image/png', '.svg': 'image/svg+xml', '.webp': 'image/webp',
  '.woff': 'font/woff', '.ttf': 'font/ttf', '.mp3': 'audio/mpeg', '.wav': 'audio/wav', '.json': 'application/json',
};
function encode(path) {
  const type = types[extname(path)];
  if (!type) throw new Error('Unsupported asset ' + path);
  return [type, read(path).toString('base64')];
}

const inline = path => {
  const [type, payload] = encode(path);
  return `data:${type};base64,${payload}`;
};
const css = file => source(file).replace(/url\(['"]\.\.\/(assets\/[^'"]+)['"]\)/g,
  (_, path) => `url("${inline(path)}")`);

const assets = {};
function collect(dir) {
  for (const file of readdirSync(join(root, dir), { withFileTypes: true })) {
    const path = dir + '/' + file.name;
    if (file.isDirectory()) collect(path);
    else if (types[extname(file.name)]) assets[path] = encode(path);
  }
}

for (const folder of ['penguins3d', 'soundfonts', 'skins', 'back']) collect('assets/' + folder);
for (const file of readdirSync(join(root, 'assets/art'))) {
  // The remaining images are static HTML and CSS references only.
  if (!['lobby.webp', 'title.webp', 'play.webp'].includes(file) && file.endsWith('.webp')) {
    const path = 'assets/art/' + file;
    assets[path] = encode(path);
  }
}

// Data URL modules cannot resolve relative imports. Preserve module identity
// with one import-map entry per file, including the play engine's re-export.
const imports = {};
for (const file of readdirSync(join(root, 'js')).filter(f => f.endsWith('.js'))) {
  const code = source('js/' + file).replace(/\bfrom (['"])\.\//g, 'from $1orchestra/');
  imports['orchestra/' + file] = 'data:text/javascript;base64,' + Buffer.from(code).toString('base64');
}

const licenses = ['fonts/OFL-LXGWWenKai.txt', 'fonts/OFL-Rajdhani.txt', 'soundfonts/LICENSE.txt']
  .map(file => source('assets/' + file)).join('\n\n');

const html = source('index.html')
  .replace(/<link rel="preload"[^>]*>/g, '')
  .replace(/<link rel="stylesheet" href="([^"]+)"[^>]*>/g, (_, path) => `<style>${css(path)}</style>`)
  .replace(/(src|href)="(assets\/[^"]+)"/g, (_, attr, path) => `${attr}="${inline(path)}"`)
  .replace('<script type="module" src="js/app.js"></script>', () => `
    <script type="text/plain" id="licenses">${licenses}</script>
    <script type="application/json" id="orchestra-assets">${JSON.stringify(assets)}</script>
    <script type="importmap">${JSON.stringify({ imports })}</script>
    <script type="module">import 'orchestra/app.js';</script>`);
if (!html.includes('id="orchestra-assets"') || /(?:src|href)="(?:assets|js|css)\//.test(html)) {
  throw new Error('The offline game still contains external files. Check index.html.');
}
mkdirSync(output, { recursive: true });
const destination = join(output, '高雅人士乐团.html');
writeFileSync(destination, html);
console.log(destination, (Buffer.byteLength(html) / 1048576).toFixed(2), 'MiB');
