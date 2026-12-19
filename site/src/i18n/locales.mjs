// The site's languages. `path` is the URL segment, `tag` the BCP 47 tag for lang and hreflang.
// English is the source and lives at the root.
export const defaultLocale = 'en';

export const locales = [
  { path: 'en', tag: 'en', name: 'English', english: 'English' },
  { path: 'tr', tag: 'tr', name: 'Türkçe', english: 'Turkish' },
  { path: 'de', tag: 'de', name: 'Deutsch', english: 'German' },
  { path: 'fr', tag: 'fr', name: 'Français', english: 'French' },
  { path: 'es', tag: 'es', name: 'Español', english: 'Spanish' },
  { path: 'it', tag: 'it', name: 'Italiano', english: 'Italian' },
  { path: 'pt-br', tag: 'pt-BR', name: 'Português (Brasil)', english: 'Portuguese (Brazil)' },
  { path: 'nl', tag: 'nl', name: 'Nederlands', english: 'Dutch' },
  { path: 'pl', tag: 'pl', name: 'Polski', english: 'Polish' },
  { path: 'ru', tag: 'ru', name: 'Русский', english: 'Russian' },
  { path: 'uk', tag: 'uk', name: 'Українська', english: 'Ukrainian' },
  { path: 'ja', tag: 'ja', name: '日本語', english: 'Japanese' },
  { path: 'ko', tag: 'ko', name: '한국어', english: 'Korean' },
  { path: 'zh-hans', tag: 'zh-Hans', name: '简体中文', english: 'Chinese (Simplified)' },
  { path: 'zh-hant', tag: 'zh-Hant', name: '繁體中文', english: 'Chinese (Traditional)' },
  { path: 'sv', tag: 'sv', name: 'Svenska', english: 'Swedish' },
  { path: 'cs', tag: 'cs', name: 'Čeština', english: 'Czech' },
  { path: 'id', tag: 'id', name: 'Bahasa Indonesia', english: 'Indonesian' },
  { path: 'vi', tag: 'vi', name: 'Tiếng Việt', english: 'Vietnamese' },
  { path: 'hi', tag: 'hi', name: 'हिन्दी', english: 'Hindi' },
];

export const localePaths = locales.map((l) => l.path);

/** The page address of a language, always with a trailing slash. */
export function localeHref(path) {
  return path === defaultLocale ? '/' : `/${path}/`;
}
