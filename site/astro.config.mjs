import { defineConfig } from 'astro/config';
import { defaultLocale, localePaths } from './src/i18n/locales.mjs';

export default defineConfig({
  site: 'https://zembil.halil.works',
  trailingSlash: 'always',
  compressHTML: true,
  devToolbar: { enabled: false },
  build: { format: 'directory', inlineStylesheets: 'never', assets: 'assets' },
  // The docs' code blocks take the site's own colours: no highlighter, no inline styles.
  markdown: { syntaxHighlight: false },
  i18n: {
    defaultLocale,
    locales: localePaths,
    routing: { prefixDefaultLocale: false },
  },
});
