// The homepage asks nothing of other sites, and nothing on it ticks while it cannot be seen. Run with the timer
// counter from webkit.test.mjs (`counted`): every timer and animation frame the page's scripts ask for adds to
// window.__fires when it runs. This file waits with the page's untouched setTimeout (window.__st), so its own waiting
// is not counted.
const wait = (ms) => new Promise((r) => window.__st(r, ms));
const fires = async (ms) => { const from = window.__fires; await wait(ms); return window.__fires - from; };
const away = (el) => { const b = box(el); return b.bottom < 0 || b.top > innerHeight || b.right < 0 || b.left > innerWidth; };
const endless = () => document.getAnimations().filter((a) => a.playState === 'running' && a.effect?.getComputedTiming().iterations === Infinity);

// at rest at the top: the hero is a picture, so nothing asks for time
scrollTo(0, 0);
await wait(1500);
const top = await fires(3000);
check('at rest at the top, no timer or animation frame runs in 3 s', top === 0, `${top} ran`);
const unseen = endless().filter((a) => a.effect.target && away(a.effect.target));
check('no endless animation runs off screen', unseen.length === 0, unseen.map((a) => a.effect.target.className?.baseVal ?? a.effect.target.className).slice(0, 5).join(', '));

// the turning "hello" runs while seen, and stops once it is scrolled away
const hello = $('#hello');
hello.scrollIntoView({ block: 'center', behavior: 'instant' });
await wait(500);
check('the hello turns while seen', (await fires(4000)) > 0, 'nothing ran');
scrollTo(0, 0);
await wait(1500);
const after = await fires(4000);
check('scrolled away, nothing runs any more', after === 0, `${after} ran`);

// every picture the pickers can show, every lazy picture: all from this site
for (const picker of document.querySelectorAll('[data-picker]')) for (const tab of picker.querySelectorAll('[role="tab"]')) tab.click();
for (const img of document.querySelectorAll('img[loading="lazy"]')) img.loading = 'eager';
await wait(2500);
// the page's own address (a local scheme here), or the site's own domain in canonical and language links
const own = (url) => { try { const u = new URL(url, location.href); return u.protocol === location.protocol && u.host === location.host || u.host === 'zembil.halil.works'; } catch { return false; } };
const asked = performance.getEntriesByType('resource').map((e) => e.name).filter((n) => !own(n));
check('nothing was asked of another site', asked.length === 0, asked.slice(0, 5).join(' '));
const refs = [...document.querySelectorAll('img, script[src], link[href], source, video, iframe, audio')]
  .flatMap((el) => ['src', 'href', 'poster', 'srcset'].map((a) => el.getAttribute(a)).filter(Boolean))
  .filter((v) => !v.startsWith('data:') && !own(v.split(/\s/)[0]));
check('no element points at another site', refs.length === 0, refs.slice(0, 5).join(' '));
const broken = [...document.querySelectorAll('img.app-pic')].filter((img) => img.getClientRects().length && !(img.complete && img.naturalWidth > 0));
check('every picture of the app on show has loaded', broken.length === 0, broken.map((img) => img.currentSrc).slice(0, 5).join(' '));
