// /<lang>/docs/search.json: the search index of every other language.
import type { APIRoute, GetStaticPaths } from 'astro';
import { searchIndex } from '../../../data/docs-search';
import { defaultLocale, locales } from '../../../i18n/locales.mjs';

export const getStaticPaths = (() => locales.filter((l) => l.path !== defaultLocale).map((l) => ({ params: { lang: l.path } }))) satisfies GetStaticPaths;

export const GET: APIRoute = async ({ params }) => new Response(JSON.stringify(await searchIndex(params.lang!)), { headers: { 'content-type': 'application/json' } });
