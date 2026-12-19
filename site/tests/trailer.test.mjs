// src/data/video.ts: which video a page shows and the player's address. The page itself is checked after the build
// (static.test.mjs) and in WebKit (webkit/features.js).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { trailer, trailerFor, embedSrc, watchHref } from '../src/data/video.ts';

const config = (over = {}) => ({ youtubeId: 'abcDEF_1-23', localized: {}, poster: '/img/trailer-poster.jpg', ...over });

test('no video, no trailer', () => {
  assert.equal(trailerFor('en', config({ youtubeId: null })), null);
  assert.equal(trailerFor('tr', config({ youtubeId: null })), null);
  if (trailer.youtubeId === null && Object.keys(trailer.localized).length === 0) assert.equal(trailerFor('en'), null);
});

test('English everywhere until a language has its own version', () => {
  assert.deepEqual(trailerFor('en', config()), { id: 'abcDEF_1-23', own: true });
  assert.deepEqual(trailerFor('de', config()), { id: 'abcDEF_1-23', own: false });
  assert.deepEqual(trailerFor('tr', config({ localized: { tr: 'trVersion_1' } })), { id: 'trVersion_1', own: true });
  assert.deepEqual(trailerFor('de', config({ localized: { tr: 'trVersion_1' } })), { id: 'abcDEF_1-23', own: false });
});

test('a wrong id stops the build', () => {
  assert.throws(() => trailerFor('en', config({ youtubeId: 'https://youtu.be/abcDEF_1-23' })), /not a YouTube video id/);
  assert.throws(() => trailerFor('en', config({ youtubeId: 'short' })), /not a YouTube video id/);
  assert.throws(() => trailerFor('tr', config({ localized: { tr: 'bad id with spaces' } })), /not a YouTube video id/);
});

test("the player is YouTube's privacy-enhanced one, started by the click", () => {
  const src = new URL(embedSrc('abcDEF_1-23', 'pt-BR'));
  assert.equal(src.origin, 'https://www.youtube-nocookie.com');
  assert.equal(src.pathname, '/embed/abcDEF_1-23');
  assert.equal(src.searchParams.get('autoplay'), '1');
  assert.equal(src.searchParams.get('rel'), '0');
  assert.equal(src.searchParams.get('hl'), 'pt-BR');
  assert.equal(watchHref('abcDEF_1-23'), 'https://www.youtube.com/watch?v=abcDEF_1-23');
});

test('the poster is our own file on this site', () => {
  assert.match(trailer.poster, /^\/img\/[\w./-]+\.(jpe?g|webp)$/);
});
