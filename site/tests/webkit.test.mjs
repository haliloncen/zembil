// Behaviour and layout tests in a real WebKit page, off screen (tools/snap.swift --test). macOS only; run
// `npm run build` first. SNAP_LOCK=<dir> makes every run wait for that directory as a lock (shared screens).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync, execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, rmdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const site = new URL('..', import.meta.url).pathname;
const dist = join(site, 'dist');
const here = join(site, 'tests', 'webkit');
const skip = process.platform !== 'darwin' ? 'macOS only' : !existsSync(join(dist, 'index.html')) ? 'run npm run build first' : false;

function snapBinary() {
  const source = join(site, 'tools', 'snap.swift');
  const dir = join(site, 'node_modules', '.cache', 'zembil-snap');
  const bin = join(dir, 'snap');
  if (!existsSync(bin) || statSync(bin).mtimeMs < statSync(source).mtimeMs) {
    mkdirSync(dir, { recursive: true });
    execFileSync('swiftc', ['-O', source, '-o', bin], { stdio: 'inherit' });
  }
  return bin;
}

const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
function locked(fn) {
  const lock = process.env.SNAP_LOCK;
  if (!lock) return fn();
  while (true) { try { mkdirSync(lock); break; } catch { sleep(3000); } }
  try { return fn(); } finally { rmdirSync(lock); }
}

/** Runs one test file in the page and returns its checks. */
function run(file, { path = '/', width = 1440, height = 900, light = false, query = '', before = '' } = {}) {
  const prelude = readFileSync(join(here, '_prelude.js'), 'utf8');
  const body = `${prelude}\n${readFileSync(join(here, file), 'utf8')}\nreturn JSON.stringify(results);`;
  const script = join(tmpdir(), `zembil-test-${process.pid}-${file}`);
  writeFileSync(script, body);
  const args = ['--root', dist, '--path', path, '--width', String(width), '--height', String(height), light ? '--light' : '--dark', '--wait', '1', '--test', script];
  if (query) args.push('--query', query);
  if (before) args.push('--before', before);
  let out;
  try { out = locked(() => spawnSync(snapBinary(), args, { encoding: 'utf8', timeout: 55000 })); } finally { rmSync(script, { force: true }); }
  const line = (out.stdout || '').split('\n').find((l) => l.startsWith('test: '));
  assert.ok(line, `no result (exit ${out.status}): ${out.stdout}${out.stderr}`);
  const text = line.slice(6);
  assert.ok(text.startsWith('['), `the page threw: ${text}`);
  return JSON.parse(text);
}

function expectAll(t, results) {
  assert.ok(results.length > 0, 'no checks ran');
  for (const r of results) assert.ok(r.ok, `${r.name}: ${r.detail}`);
}

// document.hidden is always true in a web view that is not on screen; these runs pretend a visible tab.
const visible = "window.__hidden=false;Object.defineProperty(Document.prototype,'hidden',{get(){return window.__hidden}});Object.defineProperty(Document.prototype,'visibilityState',{get(){return window.__hidden?'hidden':'visible'}});";
// Counts every timer and animation frame the page's scripts ask for, when it runs (quiet.js); window.__st is the
// untouched setTimeout, for the test's own waiting.
const counted = "(()=>{const w=window,st=w.setTimeout,si=w.setInterval,raf=w.requestAnimationFrame;w.__fires=0;w.__st=st.bind(w);const c=(f)=>typeof f==='function'?(...a)=>{w.__fires++;return f(...a)}:f;w.setTimeout=(f,...a)=>st.call(w,c(f),...a);w.setInterval=(f,...a)=>si.call(w,c(f),...a);w.requestAnimationFrame=(f)=>raf.call(w,c(f));})();";

test('the tabs above the pictures, by mouse and keyboard, and the trailer facade', { skip }, (t) => expectAll(t, run('features.js', { query: 'snap' })));
test('the tabs above the pictures in Turkish, on a light phone', { skip }, (t) => expectAll(t, run('features.js', { path: '/tr/', width: 390, height: 844, light: true, query: 'snap&theme=light' })));
test('the tabs above the pictures in Japanese', { skip }, (t) => expectAll(t, run('features.js', { path: '/ja/', width: 820, query: 'snap' })));
test('the turning hello stops for Reduce Motion and hidden tabs', { skip }, (t) => expectAll(t, run('motion.js', { before: visible })));
test('nothing from other sites, and nothing ticks while unseen', { skip }, (t) => expectAll(t, run('quiet.js', { before: visible + counted })));
for (const [path, width] of [['/', 1440], ['/tr/', 1440], ['/', 1100], ['/', 820], ['/tr/', 768], ['/', 390], ['/tr/', 390], ['/', 360], ['/', 320]]) {
  test(`layout at ${width} px, ${path}`, { skip }, (t) => expectAll(t, run('layout.js', { path, width, query: 'snap' })));
}
// A laptop's browser window (a 1440 x 900 MacBook shows about 1440 x 790 inside Safari) and others: the trailer's Play
// button and label on the first screen, in the languages whose words above it are longest.
for (const [path, width, height] of [['/de/', 1440, 790], ['/ja/', 1440, 790], ['/hi/', 1280, 720], ['/', 1512, 870], ['/tr/', 1440, 790]]) {
  test(`layout at ${width}x${height}, ${path}`, { skip }, (t) => expectAll(t, run('layout.js', { path, width, height, query: 'snap' })));
}
// The docs at the same nine widths: pages with tables, code and long words, in English, in Turkish, and in languages
// that show the English text under the "not translated yet" notice.
for (const [path, width] of [['/docs/', 1440], ['/tr/docs/shortcuts/', 1440], ['/docs/shortcuts/', 1100], ['/docs/agents-dashboard/', 820], ['/de/docs/install/', 768], ['/docs/install/', 390], ['/tr/docs/smart-paths/', 390], ['/docs/shortcuts/', 360], ['/ru/docs/claude-accounts/', 320]]) {
  test(`docs layout at ${width} px, ${path}`, { skip }, (t) => expectAll(t, run('docs-layout.js', { path, width, query: 'snap' })));
}
test('docs search: "/", typing, arrows, Escape', { skip }, (t) => expectAll(t, run('docs-search.js', { path: '/docs/tabs/' })));
test('docs search in Turkish stays in Turkish', { skip }, (t) => expectAll(t, run('docs-search.js', { path: '/tr/docs/splits/', width: 390 })));
