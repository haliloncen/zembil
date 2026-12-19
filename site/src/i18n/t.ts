import { defaultLocale, locales } from './locales.mjs';

type Tree = { [key: string]: string | Tree };
const files = import.meta.glob<Tree>('./messages/*.json', { eager: true, import: 'default' });

function flatten(tree: Tree, prefix = '', out: Record<string, string> = {}) {
  for (const [key, value] of Object.entries(tree)) {
    if (key.startsWith('_')) continue; // _meta: bookkeeping, not text
    const path = prefix ? `${prefix}.${key}` : key;
    if (typeof value === 'string') out[path] = value;
    else flatten(value, path, out);
  }
  return out;
}

const source = flatten(files[`./messages/${defaultLocale}.json`] ?? {});

/** True when a language has at least some text of its own (English always has). */
export function hasOwnText(lang: string) {
  return lang === defaultLocale || Object.keys(source).some((key) => flatten(files[`./messages/${lang}.json`] ?? {})[key] !== undefined);
}

export interface Translator {
  lang: string;
  tag: string;
  /** The text for a key, with {name} filled from vars. Falls back to English. */
  t: (key: string, vars?: Record<string, string | number>) => string;
  /** True when the key is shown in English because this language does not have it yet. */
  fallback: (key: string) => boolean;
  /** Keys this language does not have yet (on the homepage, without the docs' own). */
  missing: string[];
}

/** Keys under `docs.` belong to the documentation pages only; the homepage neither shows nor counts them. */
export const docsKey = (key: string) => key.startsWith('docs.');

/** `site`: the homepage, whose completeness leaves the docs' own words out. `docs`: a documentation page, which uses them all. */
export type Part = 'site' | 'docs';

export function translator(lang: string, part: Part = 'site'): Translator {
  const locale = locales.find((l) => l.path === lang);
  if (!locale) throw new Error(`Unknown language ${lang}`);
  const own = lang === defaultLocale ? source : flatten(files[`./messages/${lang}.json`] ?? {});
  const t = (key: string, vars?: Record<string, string | number>) => {
    const text = own[key] ?? source[key];
    if (text === undefined) throw new Error(`No English text for "${key}"`);
    return vars ? text.replace(/\{(\w+)\}/g, (m, name) => (name in vars ? String(vars[name]) : m)) : text;
  };
  return {
    lang,
    tag: locale.tag,
    t,
    fallback: (key) => lang !== defaultLocale && own[key] === undefined,
    missing: Object.keys(source).filter((key) => own[key] === undefined && (part === 'docs' || !docsKey(key))),
  };
}
