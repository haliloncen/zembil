// The search index of one language, built with the site: every page's address, title, section, description, headings
// and words. The docs' search script loads it the first time the visitor searches; nothing leaves the site.
import { docsHref, homeSlug, textLang, docsPages } from './docs';
import { plainText, shapeDocs } from './docs-html';
import { fold } from './fold';
import { translator } from '../i18n/t';

export interface SearchPage {
  /** address */ u: string;
  /** title */ t: string;
  /** section name */ s: string;
  /** description */ d: string;
  /** headings: [text, id] */ h: [string, string][];
  /** the page's text as it reads, up to `textBytes`: found words are shown in it */ x: string;
  /** the words of the rest of a longer page, folded, once each and only those `x` lacks: found, never shown */ w?: string;
}

/**
 * How much of a page's text the index keeps as it reads, in bytes of UTF-8. Beyond it a page keeps only its other
 * words, so search still finds every word of every page while each language's index stays well under 200 KB: a page in
 * Hindi or Russian is two to three times the bytes of the same page in English.
 */
export const textBytes = 6000;

const utf8 = (c: string) => { const n = c.codePointAt(0)!; return n < 0x80 ? 1 : n < 0x800 ? 2 : n < 0x10000 ? 3 : 4; };

/** The page's text as it reads up to `textBytes` (ending at a space when there is one near), and the words of the rest. */
export function searchText(text: string): Pick<SearchPage, 'x' | 'w'> {
  let bytes = 0, end = 0;
  for (const c of text) {
    bytes += utf8(c);
    if (bytes > textBytes) break;
    end += c.length;
  }
  if (end >= text.length) return { x: text };
  const space = text.lastIndexOf(' ', end);
  const cut = space > end * 0.8 ? space : end;
  const x = text.slice(0, cut).trimEnd();
  const known = new Set(fold(x).split(/\s+/));
  // from the start of the word the cut falls in, so that a word cut in two is still found whole
  const rest = [...new Set(fold(text.slice(text.lastIndexOf(' ', cut) + 1)).split(/\s+/))].filter((word) => word && !known.has(word));
  return rest.length ? { x, w: rest.join(' ') } : { x };
}

export async function searchIndex(lang: string): Promise<SearchPage[]> {
  const { t } = translator(lang, 'docs');
  const words = { note: t('docs.note'), tip: t('docs.tip'), warning: t('docs.warning'), copy: '', copied: '', copyLabel: '' };
  return (await docsPages(lang)).map((page) => {
    const { entry } = page;
    const home = page.slug === homeSlug;
    return {
      u: docsHref(lang, page.slug),
      t: home ? t('docs.title') : entry.data.title,
      s: home ? '' : t(`docs.sections.${entry.data.section}`),
      d: entry.data.description,
      h: (entry.rendered?.metadata?.headings ?? []).filter((h) => h.depth === 2 || h.depth === 3).map((h) => [h.text, h.slug] as [string, string]),
      ...searchText(plainText(shapeDocs(entry.rendered?.html ?? '', { textLang: textLang(page), pageLang: lang, words }))),
    };
  });
}
