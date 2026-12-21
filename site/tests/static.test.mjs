// Checks on the built site (run `npm run build` first): what the HTML and CSS promise visitors.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { locales } from '../src/i18n/locales.mjs';

const dist = new URL('../dist/', import.meta.url).pathname;
const skip = existsSync(join(dist, 'index.html')) ? false : 'run npm run build first';
const page = (lang) => readFileSync(join(dist, lang === 'en' ? '' : lang, 'index.html'), 'utf8');
// The stylesheets the English page links (every page links the same ones).
const css = () => [...page('en').matchAll(/<link rel="stylesheet" href="([^"]+)"/g)].map((m) => readFileSync(join(dist, m[1]), 'utf8')).join('\n');

/** The text of every `@media` block whose condition contains `condition`, braces balanced. */
function media(source, condition) {
  const out = [];
  const flat = condition.replace(/\s+/g, '');
  for (let i = source.indexOf('@media'); i !== -1; i = source.indexOf('@media', i + 1)) {
    const open = source.indexOf('{', i);
    if (!source.slice(i, open).replace(/\s+/g, '').includes(flat)) continue;
    let depth = 0, j = open;
    for (; j < source.length; j++) { if (source[j] === '{') depth++; else if (source[j] === '}' && --depth === 0) break; }
    out.push(source.slice(open + 1, j));
  }
  return out.join('\n');
}
/** Declarations of every rule in `block` whose selector list names `selector`. */
const rules = (block, selector) => [...block.matchAll(/([^{}]+)\{([^{}]*)\}/g)].filter((m) => m[1].split(',').some((s) => s.trim() === selector)).map((m) => m[2]).join(';');

/** Pixel size of a PNG, JPEG or WebP file. */
function size(file) {
  const b = readFileSync(file);
  if (b.readUInt32BE(0) === 0x89504e47) return [b.readUInt32BE(16), b.readUInt32BE(20)];
  if (b.toString('ascii', 0, 4) === 'RIFF' && b.toString('ascii', 8, 12) === 'WEBP') {
    const chunk = b.toString('ascii', 12, 16);
    if (chunk === 'VP8X') return [1 + b.readUIntLE(24, 3), 1 + b.readUIntLE(27, 3)];
    if (chunk === 'VP8L') { const bits = b.readUInt32LE(21); return [1 + (bits & 0x3fff), 1 + ((bits >> 14) & 0x3fff)]; }
    if (chunk === 'VP8 ') return [b.readUInt16LE(26) & 0x3fff, b.readUInt16LE(28) & 0x3fff];
  }
  for (let i = 2; i < b.length;) {
    const marker = b[i + 1], len = b.readUInt16BE(i + 2);
    if (marker >= 0xc0 && marker <= 0xcf && ![0xc4, 0xc8, 0xcc].includes(marker)) return [b.readUInt16BE(i + 7), b.readUInt16BE(i + 5)];
    i += 2 + len;
  }
  throw new Error(`no size in ${file}`);
}

test('Reduce Transparency and Increase Contrast have a rule for the glass', { skip }, () => {
  for (const condition of ['(prefers-reduced-transparency:reduce)', '(prefers-contrast:more)']) {
    assert.ok(rules(media(css(), condition), '.glass'), `${condition} has no rule for .glass`);
  }
});

test('the languages section claims only the site languages that exist', { skip }, () => {
  // Which languages the site is written in, from the message files themselves.
  const messages = (path) => JSON.parse(readFileSync(new URL(`../src/i18n/messages/${path}.json`, import.meta.url), 'utf8'));
  const keys = (tree, prefix = '') => Object.entries(tree).flatMap(([k, v]) => (k.startsWith('_') ? [] : typeof v === 'string' ? [`${prefix}${k}`] : keys(v, `${prefix}${k}.`)));
  // The homepage counts its own words; the docs' (docs.*) are counted on the docs pages (src/i18n/t.ts).
  const english = keys(messages('en')).filter((k) => !k.startsWith('docs.'));
  const complete = locales.filter(({ path }) => { const own = new Set(keys(messages(path))); return english.every((k) => own.has(k)); });
  const lead = (path) => page(path).split('id="lang-title"')[1].split('</p>')[0];
  for (const { path } of locales) assert.doesNotMatch(page(path), /this site come in 20|ve bu site 20/i, `/${path}/ still says the site has 20 languages`);
  if (complete.length === locales.length) {
    // Every language is written out: no page says "for now", warns that it is English, or hides from search engines.
    for (const { path } of locales) {
      const html = page(path), site = messages(path).languages.site.split('{languages}')[0].trim();
      assert.ok(!lead(path).includes(site), `/${path}/ still says which languages the site is in "for now"`);
      assert.doesNotMatch(html, /class="untranslated/, `/${path}/ still says it is not translated`);
      assert.doesNotMatch(html, /noindex/, `/${path}/ is kept out of search engines`);
      assert.equal(new Set([...html.matchAll(/<link rel="alternate" hreflang="([^"]+)"/g)].map((m) => m[1])).size, locales.length + 1, `/${path}/ does not link every language (and x-default)`);
    }
  } else {
    assert.ok(lead('en').includes('This site is in '), 'the English page names the site languages');
    for (const { english: name } of complete) assert.ok(lead('en').includes(name), `the English page does not name ${name}`);
  }
});

test('a popover inside the header takes clicks, though the header lets them through', { skip }, () => {
  const styles = css(), html = page('en');
  const header = html.split('<header class="top"')[1].split('</header>')[0];
  assert.match(rules(styles, '.top'), /pointer-events:\s*none/, 'the header no longer lets clicks through; this test can go');
  const pops = [...header.matchAll(/<[a-z]+[^>]*\spopover[\s>=][^>]*>/g)].map((m) => m[0]);
  assert.ok(pops.length > 0, 'the header has no popover');
  for (const tag of pops) {
    const classes = (tag.match(/class="([^"]*)"/)?.[1] ?? '').split(/\s+/).filter(Boolean);
    assert.ok(classes.some((c) => /pointer-events:\s*auto/.test(rules(styles, `.${c}`))), `${tag} inherits pointer-events: none, so a click on it closes it`);
  }
});

test("no mascot part has both a drawn transform and a CSS one, so mirrored parts stay on the body", { skip }, () => {
  // An SVG transform attribute and the CSS transform properties are the same property: a CSS turning point moves the
  // drawn mirror, and a CSS transform replaces it. Either one tore the bat's left wing off its body.
  const styles = css(), html = page('en');
  const blocks = [...styles.matchAll(/([^{}]+)\{([^{}]*)\}/g)].filter((m) => /(^|;)\s*(transform|transform-origin|rotate|scale|translate|animation)\s*:/.test(m[2]));
  const svgs = [...html.matchAll(/<svg[^>]*class="[^"]*\bmascot\b[^"]*"[\s\S]*?<\/svg>/g)].map((m) => m[0]);
  // the header's bat and the footer's cat and basket; the sections show the app's own pictures of them
  assert.ok(svgs.length >= 3, 'the homepage has fewer than its three mascot drawings');
  for (const svg of svgs) {
    for (const tag of svg.matchAll(/<[a-z]+\b(?=[^>]*\stransform=")[^>]*\sclass="([^"]+)"[^>]*>|<[a-z]+\b(?=[^>]*\sclass="([^"]+)")[^>]*\stransform="[^"]*"[^>]*>/g)) {
      for (const cls of (tag[1] ?? tag[2]).split(/\s+/).filter(Boolean)) {
        const hit = blocks.find((m) => new RegExp(`\\.${cls}(?![\\w-])`).test(m[1]));
        assert.ok(!hit, `.${cls} is drawn with a transform and CSS also moves it: ${hit?.[1].trim()} { ${hit?.[2].trim()} }`);
      }
    }
  }
});

test('the brew command breaks only between its parts', { skip }, () => {
  for (const { path } of locales) {
    assert.ok(page(path).includes('<span class="w">haliloncen/</span><wbr><span class="w">tap/</span><wbr><span class="w">zembil</span>'), `/${path}/`);
  }
  assert.doesNotMatch(rules(css(), '.brew-line code') + rules(media(css(), '(max-width:640px)'), '.brew-line code'), /anywhere/);
});

test('every picture exists, is drawn in its own proportions and never larger than it is', { skip }, () => {
  for (const { path } of locales) {
    const html = page(path);
    for (const m of html.matchAll(/<(img|source)\b[^>]*>/g)) {
      const tag = m[0], src = tag.match(/\b(?:src|srcset)="([^"]+)"/)?.[1];
      if (!src || !src.startsWith('/img/')) continue;
      const file = join(dist, src);
      assert.ok(existsSync(file), `/${path}/ refers to ${src}, which is not there`);
      const w = Number(tag.match(/\bwidth="(\d+)"/)?.[1]), h = Number(tag.match(/\bheight="(\d+)"/)?.[1]);
      if (!w || !h) continue;
      const [rw, rh] = size(file);
      assert.ok(Math.abs(rw / rh - w / h) < 0.01, `${src} is ${rw}x${rh} but drawn as ${w}x${h}`);
      assert.ok(rw >= w, `${src} is ${rw} wide but drawn ${w} wide`);
    }
  }
});

test('the social preview is 1200 x 630', { skip }, () => {
  assert.deepEqual(size(join(dist, 'img', 'og.png')), [1200, 630]);
});

/* ---------------------------------------------------------------- the documentation */

const content = new URL('../src/content/docs/', import.meta.url).pathname;
const docsSlugs = () => readdirSync(join(content, 'en')).filter((f) => f.endsWith('.md')).map((f) => f.slice(0, -3));
const docsPath = (lang, slug) => `${lang === 'en' ? '' : `/${lang}`}/docs/${slug === 'index' ? '' : `${slug}/`}`;
const docsPage = (lang, slug) => readFileSync(join(dist, docsPath(lang, slug), 'index.html'), 'utf8');
const frontmatter = (file) => Object.fromEntries(readFileSync(file, 'utf8').split('\n---\n')[0].split('\n').slice(1).map((l) => l.match(/^(\w+):\s*(.*)$/)).filter(Boolean).map((m) => [m[1], m[2].replace(/^"(.*)"$/, '$1')]));
const walk = (dir) => readdirSync(dir).flatMap((n) => (statSync(join(dir, n)).isDirectory() ? walk(join(dir, n)) : [join(dir, n)]));

test('every docs page is built in every language', { skip }, () => {
  const slugs = docsSlugs();
  assert.ok(slugs.length >= 16, `only ${slugs.length} docs pages`);
  assert.ok(slugs.includes('index'), 'no docs home');
  for (const { path } of locales) for (const slug of slugs) assert.ok(existsSync(join(dist, docsPath(path, slug), 'index.html')), `${docsPath(path, slug)} was not built`);
  // and nothing else: a translation always has an English original
  for (const { path } of locales) {
    const dir = join(content, path);
    if (!existsSync(dir)) continue;
    for (const f of readdirSync(dir)) assert.ok(slugs.includes(f.replace(/\.md$/, '')), `src/content/docs/${path}/${f} has no English original`);
  }
});

test('no docs page shows a bold mark as asterisks', { skip }, () => {
  // Markdown takes a closing ** for bold only with a space or punctuation after it when punctuation stands before it. Languages
  // that write the next word right there (`…**を`) use <strong> instead.
  for (const { path } of locales) {
    for (const slug of docsSlugs()) {
      const text = docsPage(path, slug).replace(/<(pre|code|script|style)\b[\s\S]*?<\/\1>/g, '').replace(/<[^>]+>/g, '');
      const at = text.indexOf('**');
      assert.equal(at, -1, `${docsPath(path, slug)}: ${text.slice(Math.max(0, at - 40), at + 60).trim()}`);
    }
  }
});

test('a docs page a language lacks shows the English text, says so and stays out of search engines', { skip }, () => {
  for (const slug of docsSlugs()) {
    for (const { path } of locales) {
      const html = docsPage(path, slug);
      const own = path === 'en' || existsSync(join(content, path, `${slug}.md`));
      const draft = frontmatter(join(content, own ? path : 'en', `${slug}.md`)).draft === 'true';
      assert.equal(/class="untranslated/.test(html), !own, `${docsPath(path, slug)}: the "not translated yet" notice`);
      assert.equal(/<article class="doc" lang="en"/.test(html), !own, `${docsPath(path, slug)}: the English text is marked lang="en"`);
      assert.equal(/<meta name="robots" content="noindex/.test(html), !own || draft, `${docsPath(path, slug)}: noindex`);
      assert.match(html, new RegExp(`<link rel="canonical" href="https://zembil\\.halil\\.works${docsPath(path, slug).replace(/\//g, '\\/')}"`), `${docsPath(path, slug)}: canonical`);
      // search engines are offered only the languages the page is written in
      for (const m of html.matchAll(/<link rel="alternate" hreflang="([^"]+)" href="https:\/\/zembil\.halil\.works([^"]+)"/g)) {
        if (m[1] === 'x-default') { assert.equal(m[2], docsPath('en', slug)); continue; }
        const lang = locales.find((l) => l.tag === m[1]).path;
        assert.ok(lang === 'en' || existsSync(join(content, lang, `${slug}.md`)), `${docsPath(path, slug)} offers ${m[1]}, which it is not written in`);
      }
    }
  }
});

test('every page links to the docs in its own language: header, footer, and the homepage', { skip }, () => {
  for (const { path } of locales) {
    const home = page(path), docs = docsPath(path, 'index');
    for (const html of [home, docsPage(path, 'install'), docsPage(path, 'index')]) {
      const header = html.split('<header class="top"')[1].split('</header>')[0], footer = html.split('<footer')[1].split('</footer>')[0];
      assert.ok(header.includes(`<a href="${docs}"`), `${path}: the header has no Docs link`);
      assert.ok(header.includes(`class="docs-btn`), `${path}: the header has no Docs button for narrow screens`);
      assert.ok(footer.includes(`<a href="${docs}"`), `${path}: the footer has no Docs link`);
    }
    assert.ok(home.split('id="install"')[1].split('</section>')[0].includes(`href="${docs}"`), `/${path}/ install section has no way into the docs`);
    assert.ok(home.split('id="faq"')[1].split('</section>')[0].includes(`href="${docsPath(path, 'troubleshooting')}"`), `/${path}/ FAQ has no way into the docs`);
  }
});

test('no internal link is broken', { skip }, () => {
  const pages = walk(dist).filter((f) => f.endsWith('.html'));
  const ids = new Map();
  const idsOf = (file) => {
    if (!ids.has(file)) ids.set(file, new Set([...readFileSync(file, 'utf8').matchAll(/\sid="([^"]+)"/g)].map((m) => m[1])));
    return ids.get(file);
  };
  let checked = 0;
  for (const file of pages) {
    const html = readFileSync(file, 'utf8');
    const where = '/' + file.slice(dist.length).replace(/index\.html$/, '');
    for (const m of html.matchAll(/\shref="([^"]+)"/g)) {
      const href = m[1].replace(/&amp;/g, '&');
      if (/^(https?:|mailto:|\/\/)/.test(href)) continue;
      const [target, hash] = href.split('#');
      let doc = file;
      if (target) {
        assert.ok(target.startsWith('/'), `${where}: relative link ${href}`);
        const path = join(dist, decodeURIComponent(target));
        doc = target.endsWith('/') ? join(path, 'index.html') : path;
        assert.ok(existsSync(doc), `${where} links to ${href}, which is not there`);
      }
      if (hash && doc.endsWith('.html')) assert.ok(idsOf(doc).has(decodeURIComponent(hash)), `${where} links to ${href}, which has no such place`);
      checked++;
    }
  }
  assert.ok(checked > 1000, `only ${checked} links checked`);
});

test('every docs picture exists, is drawn at half its size, lazily, and stays small', { skip }, () => {
  const manifest = readFileSync(new URL('../PICTURES.md', import.meta.url), 'utf8');
  // the Markdown names only pictures that the manifest says how to make
  for (const { path } of locales) {
    const dir = join(content, path);
    if (!existsSync(dir)) continue;
    for (const f of readdirSync(dir)) {
      for (const m of readFileSync(join(dir, f), 'utf8').matchAll(/\]\((\/img\/docs\/[^ )]+)/g)) {
        const id = m[1].replace(/^\/img\/docs\/(?:[a-z-]+\/)?/, '').replace(/\.webp$/, '');
        assert.match(m[1], /^\/img\/docs\/(?:[a-z-]+\/)?[a-z0-9-]+\.webp$/, `${path}/${f}: ${m[1]} is not /img/docs/[<lang>/]<id>.webp`);
        assert.ok(manifest.includes(`\`${id}\``), `${path}/${f}: ${id} is not in PICTURES.md`);
      }
    }
  }
  // the pictures in public/: WebP, at most 120 KB, per language only in a language's folder
  const pictures = join(dist, 'img', 'docs');
  if (existsSync(pictures)) {
    for (const file of walk(pictures)) {
      const rel = file.slice(pictures.length + 1);
      assert.match(rel, /^(?:[a-z-]+\/)?[a-z0-9-]+(?:\.light)?\.webp$/, `img/docs/${rel}: not <id>.webp`);
      if (rel.includes('/')) assert.ok(locales.some((l) => rel.startsWith(`${l.path}/`)), `img/docs/${rel}: not in a language's folder`);
      assert.ok(statSync(file).size <= 120 * 1024, `img/docs/${rel} is ${Math.round(statSync(file).size / 1024)} KB (at most 120)`);
    }
  }
  // what the pages show
  for (const slug of docsSlugs()) {
    for (const { path } of locales) {
      for (const m of docsPage(path, slug).matchAll(/<img\b[^>]*>/g)) {
        const tag = m[0], src = tag.match(/\bsrc="([^"]+)"/)?.[1];
        if (!src?.startsWith('/img/docs/')) continue;
        const file = join(dist, src);
        assert.ok(existsSync(file), `${docsPath(path, slug)} refers to ${src}, which is not there`);
        const [rw, rh] = size(file), w = Number(tag.match(/\bwidth="(\d+)"/)?.[1]), h = Number(tag.match(/\bheight="(\d+)"/)?.[1]);
        assert.deepEqual([w, h], [Math.round(rw / 2), Math.round(rh / 2)], `${src} is ${rw}x${rh} but drawn as ${w}x${h}`);
        assert.match(tag, /loading="lazy"/, `${src} is not loaded lazily`);
        assert.match(tag, /\balt="[^"]+"/, `${src} has no alt text`);
      }
    }
  }
});

test('every language has a search index with every docs page in it', { skip }, () => {
  const slugs = docsSlugs();
  for (const { path } of locales) {
    const file = join(dist, docsPath(path, 'index'), 'search.json');
    assert.ok(existsSync(file), `${docsPath(path, 'index')}search.json is missing`);
    const index = JSON.parse(readFileSync(file, 'utf8'));
    assert.deepEqual(new Set(index.map((p) => p.u)), new Set(slugs.map((s) => docsPath(path, s))), `${path}: the index does not list every page`);
    for (const p of index) {
      assert.ok(p.t && typeof p.x === 'string' && Array.isArray(p.h), `${path}: ${p.u} lacks its title, text or headings`);
      assert.doesNotMatch(p.x, /<\/?(?:p|a|kbd|code|span|div|img|figure|h\d|li|ul|ol|strong|em|table|tr|td|th|pre|button|svg)\b|Writer notes/, `${path}: ${p.u} has markup or writer notes in its text`);
      const html = readFileSync(join(dist, p.u, 'index.html'), 'utf8');
      for (const [, id] of p.h) assert.ok(html.includes(` id="${id}"`), `${path}: ${p.u}#${id} is not on the page`);
    }
    assert.ok(statSync(file).size < 200 * 1024, `${path}: the search index is ${Math.round(statSync(file).size / 1024)} KB`);
    assert.ok(docsPage(path, 'index').includes(`data-index="${docsPath(path, 'index')}search.json"`), `${path}: the search does not load its own language's index`);
  }
});

test('the docs sidebar lists every page and marks the one you are on', { skip }, () => {
  const slugs = docsSlugs();
  for (const { path } of ['en', 'tr', 'ja'].map((p) => ({ path: p }))) {
    for (const slug of slugs) {
      const nav = docsPage(path, slug).split('id="dnav-list"')[1].split('</nav>')[0];
      for (const other of slugs) assert.ok(nav.includes(`href="${docsPath(path, other)}"`), `${docsPath(path, slug)}: the sidebar lacks ${other}`);
      assert.equal([...nav.matchAll(/aria-current="page"/g)].length, 1, `${docsPath(path, slug)}: not exactly one current page`);
      assert.match(nav, new RegExp(`href="${docsPath(path, slug)}" aria-current="page"`), `${docsPath(path, slug)}: the current page is not marked`);
    }
  }
});

test('docs pages ask nothing from other sites and carry no inline styles from a highlighter', { skip }, () => {
  for (const slug of docsSlugs()) {
    const html = docsPage('en', slug);
    assert.doesNotMatch(html, /<(?:script|link|img|iframe)\b[^>]+(?:src|href)="(?:https?:)?\/\/(?!zembil\.halil\.works)/, `${slug} loads something from another site`);
    assert.doesNotMatch(html, /class="astro-code|<pre[^>]*style=/, `${slug} has highlighter styles`);
  }
});

test('F1 is the key everywhere: the hero names it, and nothing says F2', { skip }, () => {
  // since 2026-12-19 the hero's caption sits under the trailer, where the app's picture was
  for (const { path } of locales) {
    const html = page(path), hero = html.split('<section class="hero"')[1].split('</section>')[0];
    assert.match(hero.split('class="wrap hero-caption')[1]?.split('</p>')[0] ?? '', /<kbd>F1<\/kbd>/, `/${path}/: the hero's caption does not name F1`);
    assert.doesNotMatch(html, /<kbd>F2<\/kbd>|aria-keyshortcuts="F2"|>F2</, `/${path}/ still shows F2 as the key`);
  }
});

test('the newer sections are on every page, with their choices', { skip }, () => {
  // tabs above the app's own pictures (components/Picker.astro), and which one is chosen first
  const pickers = { paths: ['marks', 'card', 'folder', 'list'], notch: ['working', 'waiting', 'done', 'failed', 'list', 'capsule'], agents: ['summary', 'claude', 'codex'],
    menubar: ['click', 'right'], mascots: ['idle', 'busy', 'waiting', 'done', 'failed', 'asleep'], settings: ['appearance', 'panel', 'shortcuts', 'notch'] };
  const chosen = { paths: 'card', notch: 'waiting', agents: 'summary', menubar: 'click', mascots: 'idle', settings: 'panel' };
  for (const { path } of locales) {
    const html = page(path);
    for (const id of ['paths', 'agents', 'menubar', 'accounts', 'sounds', 'updates']) assert.match(html, new RegExp(`id="${id}"`), `/${path}/ lacks #${id}`);
    for (const [id, values] of Object.entries(pickers)) {
      const list = html.split(`data-picker="${id}"`)[1]?.split('role="tablist"')[1]?.split('</div>')[0] ?? '';
      assert.match(list, /^\s*aria-label="[^"]+"/, `/${path}/: the ${id} tabs have no name`);
      assert.deepEqual([...list.matchAll(/role="tab"[^>]*data-value="([^"]+)"/g)].map((m) => m[1]), values, `/${path}/: the ${id} tabs`);
      assert.deepEqual([...list.matchAll(/aria-selected="true"[^>]*data-value="([^"]+)"/g)].map((m) => m[1]), [chosen[id]], `/${path}/: ${id} starts elsewhere`);
    }
  }
});

test('no trailer and nothing of YouTube while there is no video; a facade, never a frame, once there is', { skip }, async () => {
  const { trailer, trailerFor } = await import('../src/data/video.ts');
  for (const { path } of locales) {
    const html = page(path);
    assert.doesNotMatch(html, /<iframe/, `/${path}/ has a frame`);
    assert.doesNotMatch(html, /<(?:script|link|img|iframe|video|source)\b[^>]+(?:src|href|poster)="(?:https?:)?\/\/(?!zembil\.halil\.works)/, `/${path}/ loads something from another site`);
    if (!trailerFor(path, trailer)) {
      assert.doesNotMatch(html, /id="trailer"|youtube/i, `/${path}/ shows a trailer without a video`);
    } else {
      const section = html.split('id="trailer"')[1].split('</section>')[0];
      assert.match(section, /data-embed="https:\/\/www\.youtube-nocookie\.com\/embed\//, `/${path}/: the player is not the privacy-enhanced one`);
      assert.match(section, /class="yt-play" href="https:\/\/www\.youtube\.com\/watch\?v=/, `/${path}/: no link without scripts`);
      // since 2026-12-19 the trailer is the top of the page: in the hero, before every other section, and its poster
      // is the page's first picture, loaded at once and first, at its own size so nothing moves when it arrives
      const main = html.split('<main')[1].split('</main>')[0];
      const hero = main.split('<section class="hero"')[1]?.split('</section>')[0] ?? '';
      assert.ok(hero.includes('id="trailer"'), `/${path}/: the trailer is not in the hero`);
      assert.ok(main.indexOf('id="trailer"') < main.search(/<section id="/), `/${path}/: a section comes before the trailer`);
      const media = main.match(/<(?:img|video|iframe|picture)\b[^>]*>/)?.[0] ?? '';
      assert.match(media, /\bclass="yt-poster"/, `/${path}/: the first picture is not the trailer's poster: ${media.slice(0, 120)}`);
      const attr = (name) => media.match(new RegExp(`\\s${name}="([^"]*)"`))?.[1];
      assert.equal(attr('src'), trailer.poster, `/${path}/: the poster`);
      assert.ok(attr('loading') === 'eager' && attr('fetchpriority') === 'high', `/${path}/: the poster waits`);
      assert.deepEqual([Number(attr('width')), Number(attr('height'))], size(join(dist, trailer.poster)), `/${path}/: the poster's size`);
      // the largest picture of the first screen: painted as soon as it is there, never held back by a fade or decoding
      assert.equal(attr('decoding'), undefined, `/${path}/: the poster is decoded asynchronously`);
      assert.doesNotMatch(hero.match(/<div id="trailer"[^>]*>/)?.[0] ?? '', /\breveal\b/, `/${path}/: the trailer waits for the reveal`);
      // its WebP copies, each there and as wide as it says
      for (const entry of (attr('srcset') ?? '').split(',').map((e) => e.trim()).filter(Boolean)) {
        const [src, w] = entry.split(/\s+/);
        assert.ok(existsSync(join(dist, src)), `/${path}/: the poster's ${src} is not there`);
        assert.equal(`${size(join(dist, src))[0]}w`, w, `/${path}/: ${src} is not ${w} wide`);
      }
      assert.doesNotMatch(html, /id="trailer-title"|class="sec trailer-sec"/, `/${path}/ still has the separate trailer section`);
    }
  }
});

test("every homepage section shows the app's own pictures, in the page's language", { skip }, () => {
  // How many of the app's pictures each section shows at least (components/AppShot.astro, data/pictures.ts).
  const sections = { tabs: 1, paths: 4, themes: 1, notch: 6, running: 2, agents: 3, menubar: 2, accounts: 2, mascots: 4, settings: 4, sounds: 2, transfer: 1 };
  const pub = new URL('../public', import.meta.url).pathname;
  const messages = (path) => JSON.parse(readFileSync(new URL(`../src/i18n/messages/${path}.json`, import.meta.url), 'utf8'));
  const texts = (tree) => Object.entries(tree).flatMap(([k, v]) => (k.startsWith('_') ? [] : typeof v === 'string' ? [v] : texts(v)));
  const unescape = (s) => s.replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&');
  const attr = (tag, name) => { const v = tag.match(new RegExp(`\\s${name}="([^"]*)"`))?.[1]; return v === undefined ? undefined : unescape(v); };
  /** The file a page should show for a picture: the page language's own, or the one every language shares. */
  const expected = (src, path) => {
    const m = src.match(/^\/img\/(home|docs)\/(?:[a-z-]+\/)?([a-z0-9-]+(?:\.light)?)\.webp$/);
    assert.ok(m, `${src} is not /img/<set>/[<lang>/]<id>.webp`);
    const own = `/img/${m[1]}/${path}/${m[2]}.webp`;
    return existsSync(join(pub, own)) ? own : `/img/${m[1]}/${m[2]}.webp`;
  };
  const picture = (src, where) => {
    const file = join(dist, src);
    assert.ok(existsSync(file), `${where}: ${src} is not there`);
    assert.ok(statSync(file).size <= 120 * 1024, `${where}: ${src} is ${Math.round(statSync(file).size / 1024)} KB (at most 120)`);
    // spelled as on disk, for servers that mind the case
    const dir = src.split('/').slice(0, -1).join('/');
    assert.ok(readdirSync(join(dist, dir, '..')).includes(dir.split('/').pop()), `${where}: ${src} is not spelled as its folder`);
    return size(file);
  };
  for (const { path } of locales) {
    const html = page(path);
    // the page language's own words, with their {holes}
    const own = texts(messages(path)).map((t) => new RegExp(`^${t.split(/\{\w+\}/).map((p) => p.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('.+')}$`, 's'));
    const inLanguage = (alt) => own.some((r) => r.test(alt));
    for (const [id, least] of Object.entries(sections)) {
      const where = `/${path}/ #${id}`;
      const part = html.split(`<section id="${id}"`)[1]?.split('</section>')[0];
      assert.ok(part, `${where} is missing`);
      const imgs = [...part.matchAll(/<img\b[^>]*\bclass="app-pic[^"]*"[^>]*>/g)].map((m) => m[0]);
      const dark = imgs.filter((tag) => !/\bpic-light\b/.test(attr(tag, 'class')));
      assert.ok(dark.length >= least, `${where} shows ${dark.length} of the app's pictures, not ${least}`);
      for (const tag of imgs) {
        const src = attr(tag, 'src'), light = /\bpic-light\b/.test(attr(tag, 'class'));
        assert.equal(src, expected(src, path), `${where}: ${src} is not the page language's picture`);
        if (light) assert.match(src, /\.light\.webp$/, `${where}: ${src} is marked light`);
        const [pw, ph] = picture(src, where);
        assert.deepEqual([Number(attr(tag, 'width')), Number(attr(tag, 'height'))], [Math.round(pw / 2), Math.round(ph / 2)], `${where}: ${src} (${pw}x${ph}) is not drawn at half its size`);
        assert.ok(attr(tag, 'alt')?.trim() && inLanguage(attr(tag, 'alt')), `${where}: ${src} has no alt text in the page's language: "${attr(tag, 'alt')}"`);
        assert.equal(attr(tag, 'decoding'), 'async', `${where}: ${src} is decoded in the way`);
        // the hero shows the trailer's poster (checked with the trailer); every picture of the app below it waits
        assert.equal(attr(tag, 'loading'), 'lazy', `${where}: ${src} is not loaded lazily`);
        // a light picture where the app drew one, beside the dark one
        const lightFile = src.replace(/\.webp$/, '.light.webp');
        if (!light && existsSync(join(pub, lightFile))) assert.ok(imgs.some((t) => attr(t, 'src') === lightFile && /\bpic-light\b/.test(attr(t, 'class'))), `${where}: ${src} has a light picture the page does not show`);
        // the other moods a picture can take (the mascots)
        if (attr(tag, 'data-srcs')) {
          const srcs = JSON.parse(attr(tag, 'data-srcs')), alts = JSON.parse(attr(tag, 'data-alts'));
          assert.equal(Object.keys(srcs).length, 6, `${where}: ${src} does not have six moods`);
          for (const [mood, other] of Object.entries(srcs)) {
            assert.equal(other, expected(other, path), `${where}: ${other}`);
            const [ow, oh] = picture(other, where);
            assert.deepEqual([ow, oh], [pw, ph], `${where}: ${other} is not the size of ${src}`);
            assert.ok(alts[mood]?.trim() && inLanguage(alts[mood]), `${where}: ${other} has no alt text in the page's language`);
          }
        }
      }
    }
    // the app's own tool marks, drawn as masks
    for (const m of html.matchAll(/url\((\/img\/[^)]+)\)/g)) picture(m[1], `/${path}/`);
  }
});

test('nothing on the homepage imitates the app any more', { skip }, () => {
  // the recreated desktop, terminal, island, dashboard, panels and settings (2026-12-19: the app's own pictures instead)
  const gone = ['mac', 'keycap', 'replay', 'panel', 'split-demo', 'paths-demo', 'smart-card', 'notch-demo', 'res-demo', 'rcard', 'adash', 'zmenu', 'zpanel', 'accdemo', 'apanel', 'surface', 'xfer', 'snd', 'upd', 'cast'];
  for (const { path } of locales) {
    const html = page(path), main = html.split('<main')[1].split('</main>')[0];
    for (const id of gone) assert.doesNotMatch(html, new RegExp(`\\sid="${id}"`), `/${path}/ still has #${id}`);
    assert.doesNotMatch(main, /<svg[^>]*class="[^"]*\bmascot\b/, `/${path}/ still draws a mascot of its own in a section`);
    assert.doesNotMatch(html, /app-mascots|app-settings|data-shot=/, `/${path}/ still shows an old picture`);
  }
});
