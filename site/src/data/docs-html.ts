// What a docs page's Markdown becomes after Astro has made HTML of it. Done when the page is built, not when the Markdown
// is read (Astro keeps that between builds), so a picture dropped into public/ shows on the next build.
//
//   > [!NOTE] / [!TIP] / [!WARNING]          a callout with its name in the page's words
//   ```sh … ```                               a scrollable block with a Copy button
//   <kbd>⌘</kbd><kbd>T</kbd>                  keys pressed together stay on one line
//   <!-- notes for writers -->                left out of the page
//   ![What it shows](/img/docs/en/x.webp)     a picture in the text's language (/img/docs/<lang>/x.webp, else English), sized from the file,
//   ![…](/img/docs/x.webp "Caption")          loaded lazily; alone in its paragraph it is a figure, its title the caption.
//                                             x.light.webp beside it is shown on light pages instead. A picture whose file is
//                                             not there yet is left out.
//   [link](/docs/tabs/)                       stays in the reader's language: /tr/docs/tabs/ on a Turkish page
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { imageSize } from './image-size';
import { docsHref } from './docs';
import { defaultLocale, localeHref, localePaths } from '../i18n/locales.mjs';

export interface DocsWords { note: string; tip: string; warning: string; copy: string; copied: string; copyLabel: string }

interface Options {
  /** The language the text is written in: its pictures are looked for in that language. */
  textLang: string;
  /** The language of the page's address: its links stay in it. */
  pageLang: string;
  words: DocsWords;
}

const escape = (s: string) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const attr = (tag: string, name: string) => tag.match(new RegExp(`\\s${name}="([^"]*)"`))?.[1];
const publicFile = (src: string) => join(process.cwd(), 'public', decodeURI(src));

/** Pictures are drawn at twice their size on the page, so that they are sharp on Retina screens. */
const SCALE = 2;

/** One picture as the page shows it, or nothing while its file is missing. */
function picture(tag: string, textLang: string): { html: string; caption?: string } | null {
  let src = attr(tag, 'src') ?? '';
  if (!src.startsWith('/img/docs/')) return { html: tag };
  const own = src.match(/^\/img\/docs\/([^/]+)\/(.+)$/);
  if (own && localePaths.includes(own[1])) {
    // the text's language, else English
    src = [`/img/docs/${textLang}/${own[2]}`, `/img/docs/${defaultLocale}/${own[2]}`].find((f) => existsSync(publicFile(f))) ?? src;
  }
  if (!existsSync(publicFile(src))) return null;
  const alt = attr(tag, 'alt') ?? '';
  const one = (file: string, cls?: string) => {
    const [w, h] = imageSize(publicFile(file));
    return `<img src="${file}" alt="${alt}" width="${Math.round(w / SCALE)}" height="${Math.round(h / SCALE)}" loading="lazy" decoding="async"${cls ? ` class="${cls}"` : ''}>`;
  };
  const light = src.replace(/(\.\w+)$/, '.light$1');
  const html = existsSync(publicFile(light)) ? one(src, 'pic-dark') + one(light, 'pic-light') : one(src);
  return { html, caption: attr(tag, 'title') };
}

/** Each blockquote that starts with [!NOTE], [!TIP] or [!WARNING] becomes a callout. */
function callouts(html: string, words: DocsWords): string {
  let out = '', at = 0;
  for (;;) {
    const start = html.indexOf('<blockquote>', at);
    if (start === -1) return out + html.slice(at);
    // the matching end, past any blockquote inside
    let depth = 0, i = start, end = -1;
    while (i < html.length) {
      const open = html.indexOf('<blockquote>', i), close = html.indexOf('</blockquote>', i);
      if (close === -1) break;
      if (open !== -1 && open < close) { depth++; i = open + 12; continue; }
      depth--; i = close + 13;
      if (depth === 0) { end = close; break; }
    }
    if (end === -1) return out + html.slice(at);
    const inner = html.slice(start + 12, end);
    const m = inner.match(/^\s*<p>\[!(NOTE|TIP|WARNING)\][ \t]*\n?/);
    out += html.slice(at, start);
    if (m) {
      const kind = m[1].toLowerCase() as 'note' | 'tip' | 'warning';
      const body = ('<p>' + inner.slice(m[0].length)).replace(/<p>\s*<\/p>/g, '');
      out += `<div class="callout ${kind}" role="note"><p class="callout-t">${escape(words[kind])}</p>${body}</div>`;
    } else {
      out += html.slice(start, end + 13);
    }
    at = end + 13;
  }
}

export function shapeDocs(source: string, { textLang, pageLang, words }: Options): string {
  // notes for the writers (<!-- … -->) stay in the Markdown
  let html = callouts(source.replace(/<!--[\s\S]*?-->\n?/g, ''), words);

  // keys pressed together (⌘ T), and a key with the bracket before it or the full stop after it (also CJK ones: （、。）),
  // stay on one line
  const opening = '[(（「『]', closing = '[.,;:!?)、。，．：；！？）」』]';
  const keyRun = new RegExp(`${opening}?(?:<kbd>[^<]*</kbd>(?:\\s*\\+\\s*)?){2,}${closing}?|${opening}?<kbd>[^<]*</kbd>${closing}|${opening}<kbd>[^<]*</kbd>`, 'g');
  html = html.replace(keyRun, (keys) => `<span class="keys">${keys}</span>`);
  // a button's name and its chevron ("Details ›") stay together; code blocks never hold one
  html = html.replace(/ ›/g, '\u00a0›');

  // code: scrollable with the keyboard too, and a Copy button (shown only with scripts)
  html = html.replace(/<pre([^>]*)>([\s\S]*?)<\/pre>/g, (_, attrs: string, body: string) =>
    `<div class="code"><pre${attrs} tabindex="0">${body}</pre><button type="button" class="copy-code" aria-label="${escape(words.copyLabel)}">` +
    `<svg width="14" height="14" viewBox="0 0 16 16" aria-hidden="true"><rect x="5" y="5" width="9" height="9" rx="2" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M11 3.2V3a1 1 0 0 0-1-1H3a1 1 0 0 0-1 1v7a1 1 0 0 0 1 1h.2" fill="none" stroke="currentColor" stroke-width="1.4"/></svg>` +
    `<span class="cc-l">${escape(words.copy)}</span><span class="cc-d" aria-hidden="true">${escape(words.copied)}</span></button></div>`);

  // a paragraph of pictures alone is a figure
  html = html.replace(/<p>((?:\s*<img\b[^>]*>)+)\s*<\/p>/g, (_, imgs: string) => {
    const shown = [...imgs.matchAll(/<img\b[^>]*>/g)].map((m) => picture(m[0], textLang)).filter((p) => p !== null);
    if (!shown.length) return '';
    const caption = shown.map((p) => p.caption).find(Boolean);
    return `<figure class="shot">${shown.map((p) => p.html).join('')}${caption ? `<figcaption>${caption}</figcaption>` : ''}</figure>`;
  });
  // pictures inside a sentence
  html = html.replace(/<img\b(?![^>]*\bloading=)[^>]*>/g, (tag) => picture(tag, textLang)?.html ?? '');

  // wide tables scroll inside their own box, never the page
  html = html.replace(/<table>/g, '<div class="table"><table>').replace(/<\/table>/g, '</table></div>');

  // links stay in the reader's language
  html = html.replace(/href="\/docs\/([^"]*)"/g, (_, rest: string) => `href="${docsHref(pageLang)}${rest}"`);
  html = html.replace(/href="\/(#[^"]*)?"/g, (_, hash = '') => `href="${localeHref(pageLang)}${hash}"`);
  return html;
}

/** The words of a page for the search index: no markup, no button labels. */
export function plainText(html: string): string {
  return html
    .replace(/<button[\s\S]*?<\/button>/g, ' ')
    .replace(/<(p|li|h\d|pre|div|td|th|figcaption|tr)\b[^>]*>/g, ' ')
    .replace(/<[^>]+>/g, '')
    .replace(/&(#x[0-9a-f]+|#\d+|amp|lt|gt|quot|apos|nbsp);/gi, (_, e: string) => {
      const k = e.toLowerCase();
      if (k.startsWith('#x')) return String.fromCodePoint(parseInt(k.slice(2), 16));
      if (k.startsWith('#')) return String.fromCodePoint(Number(k.slice(1)));
      return ({ amp: '&', lt: '<', gt: '>', quot: '"', apos: "'", nbsp: ' ' } as Record<string, string>)[k];
    })
    .replace(/\s+/g, ' ')
    .trim();
}
