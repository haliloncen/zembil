// The tabs above the app's own pictures, with mouse and keyboard (components/Picker.astro, scripts/picker.ts), and
// the trailer's facade. A choice swaps only the picture, the frame keeps its size, and nothing changes by itself.
const name = (s) => `${innerWidth}px ${document.documentElement.lang}: ${s}`;
const all = (sel, from = document) => [...from.querySelectorAll(sel)];
const shown = (el) => !!el && !el.closest('[hidden]') && el.getClientRects().length > 0 && getComputedStyle(el).visibility !== 'hidden';
const selected = (tabs) => tabs.findIndex((t) => t.getAttribute('aria-selected') === 'true');
const loaded = (img) => img.complete && img.naturalWidth > 0;
const size = (el) => { const b = el.getBoundingClientRect(); return `${Math.round(b.width)}x${Math.round(b.height)}`; };

const boxes = all('[data-picker]');
check(name('the pickers are there: paths, notch, agents, menu bar, mascots, settings'),
  ['paths', 'notch', 'agents', 'menubar', 'mascots', 'settings'].every((id) => boxes.some((b) => b.dataset.picker === id)),
  boxes.map((b) => b.dataset.picker).join(' '));

for (const box of boxes) {
  const id = box.dataset.picker, swap = box.hasAttribute('data-swap');
  const list = box.querySelector('[role="tablist"]'), tabs = all('[role="tab"]', list);
  const panel = (tab) => document.getElementById(tab.getAttribute('aria-controls'));
  const frame = swap ? panel(tabs[0]) : box.querySelector('.pick-frame');
  box.scrollIntoView({ block: 'center', behavior: 'instant' });

  // what VoiceOver is told
  check(name(`${id}: a named tab list with ${tabs.length} tabs, one chosen, only it in the Tab order`),
    list.getAttribute('aria-label')?.trim() && tabs.length >= 2 && tabs.filter((t) => t.getAttribute('aria-selected') === 'true').length === 1
      && tabs.every((t) => t.tabIndex === (t.getAttribute('aria-selected') === 'true' ? 0 : -1)) && tabs.every((t) => t.textContent.trim()),
    tabs.map((t) => `${t.textContent.trim()}:${t.getAttribute('aria-selected')}:${t.tabIndex}`).join(' '));
  check(name(`${id}: every tab names its panel, and the panel names the tab`),
    tabs.every((t) => panel(t)?.getAttribute('role') === 'tabpanel') && (swap || tabs.every((t) => panel(t).getAttribute('aria-labelledby') === t.id)),
    tabs.map((t) => t.getAttribute('aria-controls')).join(' '));

  const state = () => {
    const i = selected(tabs), tab = tabs[i];
    if (swap) return { i, ok: panel(tab).getAttribute('aria-labelledby') === tab.id && all('img[data-srcs]', panel(tab)).every((img) => img.getAttribute('src') === JSON.parse(img.dataset.srcs)[tab.dataset.value] && img.alt === JSON.parse(img.dataset.alts)[tab.dataset.value]) };
    return { i, ok: tabs.every((t) => panel(t).hidden === (t !== tab)) && all('img', panel(tab)).some(shown) };
  };
  const before = { frame: size(frame), page: document.documentElement.scrollHeight };

  // the mouse: every tab in turn
  const start = selected(tabs);
  let mouse = true, sizes = new Set();
  for (let i = 0; i < tabs.length; i++) {
    tabs[i].click();
    const s = state();
    if (s.i !== i || !s.ok) { mouse = false; break; }
    sizes.add(`${size(frame)} ${document.documentElement.scrollHeight}`);
  }
  check(name(`${id}: a click on each tab shows its picture and only it`), mouse, `stopped at ${selected(tabs)}`);
  check(name(`${id}: the frame and the page keep their size whatever is chosen`), sizes.size === 1 && [...sizes][0] === `${before.frame} ${before.page}`,
    `before ${before.frame} ${before.page}, then ${[...sizes].join(' | ')}`);
  const pics = swap ? all('img', frame) : all('[role="tabpanel"]:not([hidden]) img', box).filter(shown);
  check(name(`${id}: the chosen picture loads`), await until(() => pics.length && pics.every(loaded), 6000), pics.map((p) => `${p.currentSrc} ${p.complete}`).join(' '));

  // the keyboard: arrows wrap around, Home and End go to the ends, focus follows the choice
  tabs[0].click();
  tabs[0].focus();
  const steps = [['ArrowRight', 1], ['ArrowDown', 2 % tabs.length], ['ArrowLeft', 1], ['ArrowUp', 0], ['ArrowLeft', tabs.length - 1], ['ArrowRight', 0], ['End', tabs.length - 1], ['Home', 0]];
  const went = [];
  let keys = true;
  for (const [k, to] of steps) {
    key(document.activeElement, k);
    const s = state();
    went.push(`${k}→${s.i}`);
    if (s.i !== to || !s.ok || document.activeElement !== tabs[to]) { keys = false; break; }
  }
  check(name(`${id}: arrows, Home and End choose, and focus follows`), keys, went.join(' '));
  check(name(`${id}: other keys are left alone`), (() => { const ev = new KeyboardEvent('keydown', { key: 'a', bubbles: true, cancelable: true }); tabs[0].dispatchEvent(ev); return !ev.defaultPrevented && selected(tabs) === 0; })());

  // a fade only with motion
  const fadeOn = (i) => { tabs[i].click(); const p = swap ? frame : panel(tabs[i]); return p.classList.contains('pick-in'); };
  document.documentElement.dataset.motion = 'reduce';
  const quiet = !fadeOn(1) && !fadeOn(0);
  document.documentElement.dataset.motion = 'full';
  check(name(`${id}: no fade under Reduce Motion`), quiet);
  tabs[start].click();
}

// nothing changes by itself
{
  const now = boxes.map((b) => selected(all('[role="tab"]', b)));
  await sleep(3000);
  check(name('no picker moves on by itself'), boxes.every((b, i) => selected(all('[role="tab"]', b)) === now[i]), now.join(' '));
}

/* the trailer's facade, on markup like Trailer.astro's (only built once there is a video) */
{
  const youtube = () => performance.getEntriesByType('resource').filter((e) => /youtube/.test(e.name)).length;
  // since 2026-12-19 there is a video (src/data/video.ts), and since the same day it is in the hero, at the top of the
  // page; whether a page has it at all is static.test.mjs's
  const own = $('#trailer');
  check(name('trailer: the page\'s facade is in the hero, no player yet'),
    !!own && !!own.closest('section.hero') && !own.querySelector('iframe') && /^https:\/\/www\.youtube\.com\/watch\?v=[\w-]{11}$/.test(own.querySelector('.yt-play')?.href ?? '') && /^https:\/\/www\.youtube-nocookie\.com\/embed\//.test(own.querySelector('.yt')?.dataset.embed ?? ''),
    own ? own.innerHTML.slice(0, 120) : 'no trailer section');
  const wrap = document.createElement('div');
  wrap.innerHTML = '<div class="yt" data-embed="https://www.youtube-nocookie.com/embed/abcDEF_1-23?autoplay=1&amp;rel=0" data-title="Zembil, the video"><a class="yt-play" href="https://www.youtube.com/watch?v=abcDEF_1-23"><span class="yt-btn"></span></a></div>';
  document.body.append(wrap);
  const link = wrap.querySelector('.yt-play');
  check(name('trailer: nothing of YouTube before the click'), !wrap.querySelector('iframe') && youtube() === 0 && !document.querySelector('iframe'), `${youtube()} requests`);
  // the page's own handler runs first; this one stops every navigation the test would cause
  let prevented = null;
  const stop = (e) => { prevented = e.defaultPrevented; e.preventDefault(); };
  addEventListener('click', stop);
  link.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, metaKey: true }));
  check(name('trailer: ⌘-click is left to the link'), prevented === false && !wrap.querySelector('iframe'), String(prevented));
  link.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
  removeEventListener('click', stop);
  const frame = wrap.querySelector('iframe');
  check(name('trailer: the click puts the privacy-enhanced player in place'), prevented === true && frame && frame.src.startsWith('https://www.youtube-nocookie.com/embed/abcDEF_1-23?autoplay=1') && frame.title === 'Zembil, the video' && !wrap.querySelector('.yt-play'),
    `${prevented} ${frame?.src}`);
  check(name('trailer: the player may go full screen and play by itself'), frame && frame.allowFullscreen && /autoplay/.test(frame.allow), frame?.allow);
  wrap.remove();
}
