// What every part of the page shares: appearance, reduced motion, scroll reveal, "alive" while on screen,
// the light that follows the pointer on glass, copy buttons, and refraction where the browser supports it.
export const root = document.documentElement;
export const reduced = () => root.dataset.motion === 'reduce';
export const $ = <T extends Element = HTMLElement>(sel: string, from: ParentNode = document) => from.querySelector<T>(sel);
export const $$ = <T extends Element = HTMLElement>(sel: string, from: ParentNode = document) => [...from.querySelectorAll<T>(sel)];

export { Timers } from './timers';

/** Calls `fn` whenever data-motion on <html> changes: the visitor turned Reduce Motion on or off. */
export function onMotion(fn: () => void) {
  new MutationObserver(fn).observe(root, { attributes: true, attributeFilter: ['data-motion'] });
}

function appearance() {
  const seg = $('.appearance');
  if (!seg) return;
  const prefs = ['auto', 'dark', 'light'];
  const media = matchMedia('(prefers-color-scheme: light)');
  const apply = (pref: string, store: boolean) => {
    root.dataset.pref = pref;
    root.dataset.appearance = pref === 'auto' ? (media.matches ? 'light' : 'dark') : pref;
    seg.style.setProperty('--i', String(prefs.indexOf(pref)));
    for (const b of $$('button', seg)) b.setAttribute('aria-checked', String(b.dataset.pref === pref));
    if (store) try { localStorage.setItem('zembil.appearance', pref); } catch { /* private mode */ }
  };
  apply(root.dataset.pref || 'auto', false);
  seg.addEventListener('click', (e) => {
    const b = (e.target as Element).closest<HTMLButtonElement>('button[data-pref]');
    if (b) apply(b.dataset.pref!, true);
  });
  seg.addEventListener('keydown', (e) => {
    if (e.key !== 'ArrowRight' && e.key !== 'ArrowLeft') return;
    const i = (prefs.indexOf(root.dataset.pref || 'auto') + (e.key === 'ArrowRight' ? 1 : 2)) % 3;
    apply(prefs[i], true);
    $<HTMLButtonElement>(`button[data-pref="${prefs[i]}"]`, seg)?.focus();
    e.preventDefault();
  });
  media.addEventListener('change', () => root.dataset.pref === 'auto' && apply('auto', false));
  matchMedia('(prefers-reduced-motion: reduce)').addEventListener('change', (e) => {
    if (!new URLSearchParams(location.search).has('motion')) root.dataset.motion = e.matches ? 'reduce' : 'full';
  });
}

function observers() {
  // Reveal once; mark "alive" while on screen so that CSS animations only run where they can be seen.
  const reveal = new IntersectionObserver((entries) => {
    for (const e of entries) if (e.isIntersecting) { e.target.classList.add('in'); reveal.unobserve(e.target); }
  }, { rootMargin: '0px 0px -8% 0px' });
  $$('.reveal').forEach((el) => reveal.observe(el));
  const alive = new IntersectionObserver((entries) => {
    for (const e of entries) {
      e.target.classList.toggle('alive', e.isIntersecting);
      e.target.dispatchEvent(new CustomEvent(e.isIntersecting ? 'shown' : 'hidden'));
    }
  }, { rootMargin: '60px' });
  $$('[data-alive]').forEach((el) => alive.observe(el));
  document.addEventListener('visibilitychange', () => root.classList.toggle('paused', document.hidden));
}

function pointerLight() {
  // Glass with data-light gets --lx/--ly (the highlight) and --la (the rim's angle) from the pointer.
  // Rectangles are read once per frame at most, and only for glass that is on screen.
  if (!matchMedia('(hover: hover) and (pointer: fine)').matches) return;
  const live = new Set<HTMLElement>();
  const io = new IntersectionObserver((entries) => {
    for (const e of entries) (e.isIntersecting ? live.add(e.target as HTMLElement) : live.delete(e.target as HTMLElement));
  });
  $$('[data-light]').forEach((el) => io.observe(el));
  let x = 0, y = 0, queued = false;
  const frame = () => {
    queued = false;
    const rects = [...live].map((el) => [el, el.getBoundingClientRect()] as const);
    for (const [el, r] of rects) {
      const lx = x - r.left, ly = y - r.top;
      const near = lx > -160 && ly > -160 && lx < r.width + 160 && ly < r.height + 160;
      el.style.setProperty('--lx', `${lx.toFixed(0)}px`);
      el.style.setProperty('--ly', `${ly.toFixed(0)}px`);
      el.style.setProperty('--lo', near ? '1' : '.35');
      const angle = Math.atan2(ly - r.height / 2, lx - r.width / 2) * 180 / Math.PI + 90;
      el.style.setProperty('--la', `${angle.toFixed(0)}deg`);
    }
  };
  addEventListener('pointermove', (e) => {
    x = e.clientX; y = e.clientY;
    if (!queued) { queued = true; requestAnimationFrame(frame); }
  }, { passive: true });
}

function copyButtons() {
  document.addEventListener('click', async (e) => {
    const b = (e.target as Element).closest<HTMLElement>('[data-copy]');
    if (!b) return;
    try { await navigator.clipboard.writeText(b.dataset.copy!); } catch { return; }
    b.classList.add('done');
    const say = b.querySelector('.copied');
    say?.removeAttribute('aria-hidden');
    setTimeout(() => { b.classList.remove('done'); say?.setAttribute('aria-hidden', 'true'); }, 1600);
  });
}

function refraction() {
  // Chromium takes SVG filters in backdrop-filter; draw the displacement map once and turn it on there only.
  const ua = (navigator as Navigator & { userAgentData?: { brands: { brand: string }[] } }).userAgentData;
  if (!ua?.brands?.some((b) => /Chromium/.test(b.brand))) return;
  const n = 96, c = document.createElement('canvas');
  c.width = c.height = n;
  const g = c.getContext('2d');
  if (!g) return;
  const img = g.createImageData(n, n), edge = n * 0.16;
  for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) {
    const dx = i < edge ? (edge - i) / edge : i > n - 1 - edge ? -(i - (n - 1 - edge)) / edge : 0;
    const dy = j < edge ? (edge - j) / edge : j > n - 1 - edge ? -(j - (n - 1 - edge)) / edge : 0;
    const k = (j * n + i) * 4;
    img.data[k] = 128 + dx * dx * Math.sign(dx) * 127;
    img.data[k + 1] = 128 + dy * dy * Math.sign(dy) * 127;
    img.data[k + 2] = 128;
    img.data[k + 3] = 255;
  }
  g.putImageData(img, 0, 0);
  document.getElementById('zr-map')?.setAttribute('href', c.toDataURL());
  root.classList.add('refract-on');
}

export function initCommon() {
  appearance();
  observers();
  pointerLight();
  copyButtons();
  if (!reduced()) refraction();
}
