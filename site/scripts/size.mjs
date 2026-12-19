// After a build: bytes of HTML, CSS and JS per page (raw and gzip), and the images.
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join, extname, relative } from 'node:path';
import { gzipSync } from 'node:zlib';

const dist = new URL('../dist/', import.meta.url).pathname;
const walk = (dir) => readdirSync(dir).flatMap((n) => (statSync(join(dir, n)).isDirectory() ? walk(join(dir, n)) : [join(dir, n)]));
const files = walk(dist);
const kb = (n) => (n / 1024).toFixed(1).padStart(7) + ' kB';
const size = (f) => { const b = readFileSync(f); return [b.length, gzipSync(b, { level: 9 }).length]; };
const pages = files.filter((f) => f.endsWith('index.html'));
console.log('\npage                      html (gzip)            css (gzip)            js (gzip)');
for (const page of pages.sort()) {
  const html = readFileSync(page, 'utf8');
  const refs = (re) => [...html.matchAll(re)].map((m) => join(dist, m[1]));
  const css = refs(/<link[^>]+href="\/([^"]+\.css)"/g).map(size);
  // a page's scripts and the chunks they import (shared between the homepage and the docs)
  const seen = new Set(), queue = refs(/<script[^>]+src="\/([^"]+\.js)"/g);
  while (queue.length) {
    const f = queue.shift();
    if (seen.has(f)) continue;
    seen.add(f);
    for (const m of readFileSync(f, 'utf8').matchAll(/(?:\bimport|\bfrom)\s*\(?\s*["']\.\/([^"']+\.js)["']/g)) queue.push(join(dist, 'assets', m[1]));
  }
  const js = [...seen].map(size);
  const sum = (a) => a.reduce((s, x) => [s[0] + x[0], s[1] + x[1]], [0, 0]);
  const [h, hg] = size(page), [c, cg] = sum(css), [j, jg] = sum(js);
  console.log(`${('/' + relative(dist, page).replace('index.html', '')).padEnd(18)} ${kb(h)} (${kb(hg)})  ${kb(c)} (${kb(cg)})  ${kb(j)} (${kb(jg)})`);
}
const images = files.filter((f) => ['.png', '.jpg', '.webp', '.svg'].includes(extname(f)));
console.log(`\nimages: ${images.length} files, ${kb(images.reduce((s, f) => s + statSync(f).size, 0))}`);
