// /docs/search.json: the English search index.
import type { APIRoute } from 'astro';
import { searchIndex } from '../../data/docs-search';
import { defaultLocale } from '../../i18n/locales.mjs';

export const GET: APIRoute = async () => new Response(JSON.stringify(await searchIndex(defaultLocale)), { headers: { 'content-type': 'application/json' } });
