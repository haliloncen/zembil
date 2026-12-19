// Keeps the message files honest.
//
//   npm run i18n          write _meta (status and the keys still in English) into every language file
//   npm run check:i18n    fail if a file has keys English does not, lost a {placeholder} or an HTML tag,
//                         or if a language that must be complete is not
//
// English (en.json) is the source. A missing key falls back to English on the page and is marked there.
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import { locales, defaultLocale } from '../src/i18n/locales.mjs';

const dir = new URL('../src/i18n/messages/', import.meta.url);
const mustBeComplete = ['en', 'tr'];
const check = process.argv.includes('--check');

const read = (lang) => {
  const file = new URL(`${lang}.json`, dir);
  return existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : null;
};
const flatten = (tree, prefix = '', out = {}) => {
  for (const [key, value] of Object.entries(tree)) {
    if (key.startsWith('_')) continue;
    const path = prefix ? `${prefix}.${key}` : key;
    if (typeof value === 'string') out[path] = value;
    else flatten(value, path, out);
  }
  return out;
};
const marks = (text) => [...(text.match(/\{\w+\}|<\/?\w+>/g) ?? [])].sort().join(' ');

const source = flatten(read(defaultLocale));
let problems = 0;
const rows = [];

for (const { path: lang, name } of locales) {
  if (lang === defaultLocale) continue;
  const tree = read(lang) ?? {};
  const own = flatten(tree);
  const missing = Object.keys(source).filter((k) => own[k] === undefined);
  const extra = Object.keys(own).filter((k) => source[k] === undefined);
  const broken = Object.keys(own).filter((k) => source[k] !== undefined && marks(own[k]) !== marks(source[k]));
  for (const k of extra) { problems++; console.error(`${lang}: "${k}" is not in English`); }
  for (const k of broken) { problems++; console.error(`${lang}: "${k}" has ${marks(own[k]) || 'no marks'}, English has ${marks(source[k]) || 'none'}`); }
  if (mustBeComplete.includes(lang) && missing.length) { problems++; console.error(`${lang}: must be complete, ${missing.length} keys missing`); }
  const status = missing.length === 0 ? 'complete' : missing.length === Object.keys(source).length ? 'untranslated' : 'partial';
  rows.push(`${lang.padEnd(8)} ${status.padEnd(13)} ${String(Object.keys(source).length - missing.length).padStart(4)}/${Object.keys(source).length}`);
  if (!check) {
    const { _meta, ...rest } = tree;
    const meta = { name, status, ...(missing.length ? { untranslated: missing } : {}) };
    writeFileSync(new URL(`${lang}.json`, dir), JSON.stringify({ _meta: meta, ...rest }, null, 2) + '\n');
  }
}

console.log(rows.join('\n'));
if (problems) { console.error(`${problems} problem(s)`); process.exit(1); }
