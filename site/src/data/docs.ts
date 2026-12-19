// The documentation: its sections, its pages in every language, and where each one lives.
//
// Pages are Markdown files, src/content/docs/<lang>/<slug>.md (see README, "Documentation"). English is the source: every
// other language may have any subset of its pages, and a page it lacks is shown in English, marked so and kept out of
// search engines, as the homepage does with missing words.
import { getCollection, type CollectionEntry } from 'astro:content';
import { defaultLocale, locales } from '../i18n/locales.mjs';

/** The sidebar's sections, in order. Their names are the messages `docs.sections.<id>`. */
export const sections = ['start', 'terminal', 'look', 'agents', 'app', 'help'] as const;
export type Section = (typeof sections)[number];

/** The docs home's slug: /docs/ itself. */
export const homeSlug = 'index';

/** /docs/ and /docs/<slug>/ in English, /<lang>/docs/ and /<lang>/docs/<slug>/ in the others. */
export function docsHref(lang: string, slug: string = homeSlug): string {
  const root = lang === defaultLocale ? '/docs/' : `/${lang}/docs/`;
  return slug === homeSlug ? root : `${root}${slug}/`;
}

/** The search index of a language. */
export const searchHref = (lang: string) => `${docsHref(lang)}search.json`;

export type Entry = CollectionEntry<'docs'>;

export interface DocPage {
  slug: string;
  /** The language of the page's address. */
  lang: string;
  /** Its text: the page's own language, or the English one standing in. */
  entry: Entry;
  /** False when the English text stands in for a page this language does not have yet. */
  translated: boolean;
  /** The languages this page is written in, English first: these are offered to search engines. */
  languages: string[];
  /** A page still being written: it says so and stays out of search engines. */
  draft: boolean;
}

let byKey: Map<string, Entry> | undefined;

/** Every docs file, checked: a known language, an English original for each translation, a known section. */
async function load(): Promise<Map<string, Entry>> {
  if (byKey) return byKey;
  const map = new Map<string, Entry>();
  const known = new Set(locales.map((l) => l.path));
  for (const entry of await getCollection('docs')) {
    // From the file's path, not the entry's id: the id of en/index.md is "en".
    const [lang, file, ...rest] = (entry.filePath ?? '').replace(/^.*?src\/content\/docs\//, '').split('/');
    const slug = file?.replace(/\.md$/, '');
    if (!slug || rest.length) throw new Error(`docs: ${entry.filePath} is not src/content/docs/<lang>/<slug>.md`);
    if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(slug)) throw new Error(`docs: ${entry.filePath}: a page's file name is its address, in lower case with dashes`);
    if (!known.has(lang)) throw new Error(`docs: ${entry.id} is in an unknown language "${lang}"`);
    const section = entry.data.section;
    if (slug === homeSlug ? section !== 'home' : !(sections as readonly string[]).includes(section)) {
      throw new Error(`docs: ${entry.id} has section "${section}"; use one of ${sections.join(', ')}${slug === homeSlug ? ' (the home page: "home")' : ''}`);
    }
    map.set(`${lang}/${slug}`, entry);
  }
  for (const key of map.keys()) {
    const [lang, slug] = key.split('/');
    if (lang !== defaultLocale && !map.has(`${defaultLocale}/${slug}`)) throw new Error(`docs: ${key} has no English original (${defaultLocale}/${slug}.md)`);
  }
  if (!map.has(`${defaultLocale}/${homeSlug}`)) throw new Error(`docs: ${defaultLocale}/${homeSlug}.md (the docs home) is missing`);
  byKey = map;
  return map;
}

/** All pages in a language, home first, then by section and order: the reading order of "Previous" and "Next". */
export async function docsPages(lang: string): Promise<DocPage[]> {
  const map = await load();
  const english = [...map.entries()].filter(([key]) => key.startsWith(`${defaultLocale}/`)).map(([key, entry]) => ({ slug: key.split('/')[1], entry }));
  const rank = (slug: string, e: Entry) => (slug === homeSlug ? -1 : sections.indexOf(e.data.section as Section));
  english.sort((a, b) => rank(a.slug, a.entry) - rank(b.slug, b.entry) || a.entry.data.order - b.entry.data.order || a.slug.localeCompare(b.slug));
  return english.map(({ slug, entry: original }) => {
    const own = map.get(`${lang}/${slug}`);
    const entry = own ?? original;
    return {
      slug,
      lang,
      entry,
      translated: lang === defaultLocale || own !== undefined,
      languages: locales.filter((l) => map.has(`${l.path}/${slug}`)).map((l) => l.path),
      draft: entry.data.draft === true,
    };
  });
}

/** The language a page's text is written in. */
export const textLang = (page: DocPage) => (page.translated ? page.lang : defaultLocale);
