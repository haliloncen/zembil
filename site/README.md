# Zembil website

The site for Zembil at **https://zembil.halil.works**. It is a static [Astro](https://astro.build) site: the homepage and the documentation in 20 languages, no web fonts, no cookies, no trackers, no requests to other servers (the one exception is the trailer's player, and only after the visitor presses Play; see "The trailer"). Everything that moves is plain HTML, CSS and a little TypeScript (about 13 kB gzip on the homepage), and every animation stops while it cannot be seen or when the visitor asks for reduced motion.

## Run it

Node 22.23 or later (CI uses Node 24).

```sh
cd site
npm ci
npm run dev        # http://localhost:4321
```

`npm run build` writes the site to `dist/` and prints the size of every page (HTML, CSS, JS, raw and gzip). `npm run preview` serves `dist/`.

## Tests

```sh
npm run build && npm test
```

| File | What it checks |
|---|---|
| `tests/static.test.mjs` | The built pages and CSS: Reduce Transparency and Increase Contrast have a rule for the glass, the app's settings picture only on pages in its language, localised menu bars in the notch demo, the languages line, where the brew command may break, every picture's real size, F1 as the key everywhere (named in the hero's caption), the newer sections (smart paths, agents dashboard, menu bar, Claude accounts, sounds and updates) on every page, no trailer and nothing of YouTube's while `src/data/video.ts` has no video, and once it has one the trailer at the top of the hero, its poster the page's first picture, loaded at once, never faded in or decoded later, and its WebP copies as wide as they say. The docs: every page in every language, the English stand-in with its notice and `noindex`, Docs links in the header, footer and homepage, no broken internal link or `#` place anywhere on the site, every docs picture (listed in `PICTURES.md`, at most 120 KB, drawn at half its size, lazy, with alt text), a search index per language, the sidebar, no requests to other sites |
| `tests/timers.test.mjs` | `src/scripts/timers.ts` with Node's mock clock: holding and releasing timers |
| `tests/trailer.test.mjs` | `src/data/video.ts`: the player's address (youtube-nocookie.com, autoplay after the click), a wrong id stops the build, a language's own version and the English fallback |
| `tests/webkit.test.mjs` | Behaviour and layout in a real WebKit page off screen (macOS only, via `tools/snap.swift --test`): Undo in the settings-file demo, the hero's keys (`exit`, F1, Escape), the newer miniatures with mouse and keyboard (smart paths, the agents' tabs and ranges, Zembil's panel, switching and renaming accounts, the sounds and updates switches) and the trailer's facade (no frame until the click, then a youtube-nocookie.com player), the film waiting while unseen, demos stopping for Reduce Motion and hidden tabs, and the layout at nine widths from 1440 to 320 px; the docs at nine widths too (nothing sticks out sideways, the header fits, the pages fold behind Menu on narrow screens) and the docs search with the keyboard |

The WebKit tests compile `tools/snap.swift` into `node_modules/.cache` the first time. `SNAP_LOCK=<dir>` makes every page wait for that directory as a lock, for machines where screen time is shared.

## How it is put together

| Where | What |
|---|---|
| `src/pages/index.astro`, `src/pages/[lang]/index.astro` | English at `/`, every other language at `/<code>/` |
| `src/pages/docs/`, `src/pages/[lang]/docs/` | The documentation at `/docs/` and `/<code>/docs/`, and each language's search index (`search.json`); see "Documentation" |
| `src/components/Header.astro`, `Footer.astro`, `src/styles/chrome.css`, `src/scripts/chrome.ts` | What every page wears: the header bar with its languages and the bat, the footer with the developer card |
| `src/components/Hero.astro` | The hero: what Zembil is, the download button and the brew command, under them the trailer (`src/components/Trailer.astro`, see "The trailer") and the caption that names F1 |
| `src/components/sections/` | One file per section, each with its live miniature (logic in `src/scripts/demos.ts`; the newer sections, `Paths`, `Agents`, `MenuBar`, `Accounts`, `Sounds`, and the trailer's facade in `src/scripts/features.ts` and `src/styles/features.css`) |
| `src/components/AppShot.astro` | A picture the app drew itself, from the docs' list (`PICTURES.md`), next to a section's miniature: `public/img/docs/<lang>/<id>.webp` in the page's own language (or the neutral `<id>.webp`). Until that file exists nothing is rendered, so the homepage never waits for a picture |
| `src/data/video.ts` | The trailer (see "The trailer") |
| `src/components/mascots/` | The bat, Tekir, Alev and Zembil as SVG: every mood is in one drawing, `data-mood` picks it |
| `src/styles/glass.css` | Liquid Glass: blur and saturation, the rim, the light that follows the pointer, refraction in Chromium |
| `src/data/themes.ts` | The 12 themes from the app's catalogue that the page can wear |
| `src/i18n/` | Languages (`locales.mjs`), the translator (`t.ts`) and the message files (`messages/*.json`) |
| `public/img/` | Icons and pictures the app drew itself: its settings (Turkish, so only on `/tr/` until the app draws them in other languages; see `shots` in `Settings.astro`) and every mascot in every mood (`tools/mascot-sheet.zsh`: a wide sheet and a tall one for phones) |
| `tools/snap.swift` | Takes pictures of the built site without a screen or a browser (see below) |

Behaviour worth knowing:

- Without JavaScript, or with reduced motion, the page is complete and still: the panel is open with the finished session, every section is visible.
- `?theme=light|dark`, `?motion=reduce` and `?snap` in the address are for pictures; they are not stored. `?snap` turns transitions off and gives `window.hero.at(lines, state, mood, open)` to put the hero in any moment of its story.
- The terminal text in the demos stays English in every language, like a real terminal.

## Languages

English (`en.json`) is the source. Any key a language does not have yet is shown in English, marked `lang="en"`, and the page says so at the top. A page that is still all English gets `noindex` and is left out of the `hreflang` links, so it does not compete with the English page.

Translate a language:

1. Open `src/i18n/messages/<code>.json`. `_meta.untranslated` lists the keys still missing.
2. Copy keys from `en.json` and translate them. Any subset works; keep `{placeholders}` and tags like `<kbd>` as they are.
3. `npm run i18n` updates `_meta`, `npm run check:i18n` fails on a key English does not have, a lost placeholder or tag, or an incomplete English or Turkish.

Add a new language: add a line to `src/i18n/locales.mjs` (`path` for the address, `tag` in BCP 47, `name` in its own language, `english`), create `messages/<path>.json` containing `{}`, then `npm run i18n`.

## Documentation

Pages are Markdown files, `src/content/docs/<lang>/<slug>.md`; the file name is the address (`tabs.md` is `/docs/tabs/`, `/tr/docs/tabs/`). English is the source and has every page; `index.md` is the docs home.

```md
---
title: Tabs                      # the heading and the <title>
description: Open, move, …       # under the heading, in search engines and on the docs home
section: terminal                # start, terminal, look, agents, app, help (src/data/docs.ts); the home has "home"
order: 2                         # its place in the section
draft: true                      # still being written: says so, stays out of search engines (drop it when done)
---
```

What the Markdown can hold (`src/data/docs-html.ts` shapes it when the site is built):

- `<kbd>⌘</kbd><kbd>T</kbd>` for keys; keys pressed together stay on one line.
- `> [!NOTE]`, `> [!TIP]`, `> [!WARNING]` as the first line of a quote make a callout, named in the page's language.
- Code blocks get a Copy button. No highlighter: the site's own colours, no inline styles.
- Links between pages as `/docs/<slug>/` (and `/#install` for the homepage); on a page in another language they stay in that language.
- `![What it shows](/img/docs/en/<id>.webp "Caption")`: a picture from `PICTURES.md`. Pictures are 2x and drawn at half their size, lazily; alone in a paragraph they are a figure with the title as caption. How they are made and named: `PICTURES.md`.
- `<!-- notes for writers -->` are left out of the page and the search.

Translate a page: copy `en/<slug>.md` to `<lang>/<slug>.md` and translate it (frontmatter too, except `section` and `order`). A language without the page shows the English text with the "not translated yet" notice and `noindex`, and the other languages offer search engines only the languages the page is written in. The docs' own words (sidebar, search, "On this page", section names) are the `docs.*` keys in the message files; the homepage does not count them, so a language is complete on the homepage without them.

Search runs in the page: each language's `search.json` (title, section, description, headings, text) is built with the site and loaded the first time the visitor searches. A page keeps its first 6000 bytes of text as it reads, for the piece shown under a result; the rest of a longer page is kept only as its other words, once each, so every word is still found and every index stays under its 200 KB budget (Hindi and Russian take two to three times the bytes of English). The page's English address counts too, so `split` finds Splits in every language. <kbd>/</kbd> focuses it, arrows choose, Return opens, Escape closes.

## Pictures without a screen

```sh
swiftc -O tools/snap.swift -o /tmp/snap
/tmp/snap --root dist --path /tr/ --width 1440 --height 900 --dark --query snap --out tr.png
/tmp/snap --root dist --path / --width 390 --height 844 --full --light --query "snap&theme=light" --out mobile.png
/tmp/snap --root dist --path / --width 1440 --query snap --eval "hero.at(11,'waiting','waiting',false)" --out waiting.png
```

`--test FILE` takes no picture: it runs FILE as the body of an async function in the page and prints what it returns; `--before JS` runs at document start, before the page's own scripts.

The social preview `public/img/og.png` (1200 × 630) is shot at 1440 × 756 and scaled down, with the panel made solid because these pictures have no blur:

```sh
/tmp/snap --root dist --width 1440 --height 756 --dark --query snap --out og-2x.png --eval "var s=document.createElement('style');s.textContent='.top{display:none!important}.eyebrow{visibility:hidden}.panel-bg{background:var(--t-bg)!important}';document.head.append(s);hero.at(9,'working','busy',true);scrollTo({top:document.querySelector('.hero-title').getBoundingClientRect().top+scrollY-26,behavior:'instant'})"
magick og-2x.png -resize 1200x630 public/img/og.png
```

It uses a WKWebView in a window far outside every display, serves `dist/` through its own URL scheme and blocks every http(s) request. `--full` shoots the page one screen at a time and joins the pieces. Two limits: backdrop blur is not drawn in these pictures (glass shows only its tint and rim), and the page counts as hidden, so timers are slow; use `?snap` and `hero.at` rather than waiting for the film.

## The trailer

`src/data/video.ts` says which video the homepage shows, at the top of the page in the hero, under the download button (`src/components/Trailer.astro`; since 2026-12-19 in place of the app's picture of its panel):

```ts
export const trailer: Trailer = {
  youtubeId: null,                    // the 11 characters after watch?v=; null: no trailer at all
  localized: {},                      // { tr: '…', de: '…' }: a language's own version; others show English and say so
  poster: '/img/trailer-poster.jpg',  // our own 16:9 still, 1920 × 1080 or 1280 × 720, under 200 KB (the page's first picture, loaded at once); left out until it exists
  // duration: '1:24',                // shown on the Play button when set
};
```

The trailer is a facade: our own poster and a Play button. The page asks nothing of YouTube until the visitor presses Play; then `src/scripts/features.ts` (`trailer`) puts a `youtube-nocookie.com` player, started by that click, in the poster's place. Without JavaScript the button is a plain link to the video on youtube.com; a click with ⌘ or another modifier opens it there too. A wrong id stops the build.

To publish it: upload the video, put its id in `youtubeId`, add the poster, `npm run build && npm test`. WebP copies beside the poster are used when they are there (phones take the small one):

```sh
cwebp -q 80 -m 6 public/img/trailer-poster.jpg -o public/img/trailer-poster.webp
cwebp -q 80 -m 6 -resize 960 540 public/img/trailer-poster.jpg -o public/img/trailer-poster-960.webp
```

The video is as wide as the hero allows but no wider than lets its Play button and label show on the first screen of a laptop's browser window (`--above` in `src/styles/hero.css`); the WebKit layout tests hold that at 1440 × 790 and other laptop sizes in the languages with the longest words.

## Real recordings

`RECORDINGS.md` lists the screen recordings to make on a real Mac. Put `public/rec/<id>.mp4` (and `<id>.jpg` as its poster) in place and the next build shows it; until then nothing is rendered in its place.

## Publish with GitHub Pages (steps for the owner)

Nothing here has been run. The workflow is `.github/workflows/pages.yml` at the repository root; it builds `site/` and deploys `site/dist`.

1. Create the repository `haliloncen/zembil` and push `main` with `site/` and `.github/`. GitHub Pages from a private repository needs a paid plan, and visitors can only download release files from a public repository.
2. Settings → Pages → Build and deployment → Source: **GitHub Actions**.
3. Settings → Pages → Custom domain: `zembil.halil.works`, Save. (`public/CNAME` holds the same name; with Actions it is the setting that counts.)
4. At the DNS provider of `halil.works`, add a `CNAME` record: name `zembil`, value `haliloncen.github.io`.
5. Recommended: verify `halil.works` under your GitHub account → Settings → Pages → Verified domains, so nobody else can claim the subdomain.
6. When the certificate is ready, tick **Enforce HTTPS**.
7. Push to `main` (or Actions → Website → Run workflow). The site is live a minute later.

The download button points to `https://github.com/haliloncen/zembil/releases/latest` and the Homebrew line to `haliloncen/tap/zembil`; both work once the first release and the tap exist.

## Licence

The site's code is under Apache 2.0, like the app. The name Zembil, the icon and the mascots are not covered by the licence.

Dependencies: Astro and its tree are MIT, ISC, Apache 2.0 and BSD. A few packages that only run during the build carry other licences: `lightningcss` (MPL 2.0), the optional `sharp` image library with libvips (LGPL 3.0, unused here), `lru-cache`, `sax`, `common-ancestor-path` (Blue Oak) and `mdn-data` (CC0). None of them is part of `dist/`, which holds only this site's own HTML, CSS, JS and pictures.
