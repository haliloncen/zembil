// Tabs above the app's own pictures (components/Picker.astro, sections/Mascots.astro): a click, the arrow keys, Home or
// End choose a picture, and only the picture changes. Nothing changes by itself and nothing runs on a timer. A tab
// either shows its own panel, or (data-swap) gives the one panel's pictures its own files (data-srcs, data-alts).
import { $$, root } from './common';

function picker(box: HTMLElement) {
  const tabs = $$<HTMLButtonElement>('[role="tab"]', box);
  if (!tabs.length) return;
  const pane = (tab: HTMLElement) => document.getElementById(tab.getAttribute('aria-controls') ?? '');
  const shared = box.hasAttribute('data-swap');

  const choose = (i: number, focus = false) => {
    const tab = tabs[i];
    if (tab.getAttribute('aria-selected') === 'true') { if (focus) tab.focus(); return; }
    const value = tab.dataset.value ?? '';
    tabs.forEach((t, j) => { t.setAttribute('aria-selected', String(i === j)); t.tabIndex = i === j ? 0 : -1; });
    const shown = pane(tab);
    if (shared && shown) {
      for (const img of $$<HTMLImageElement>('img[data-srcs]', shown)) {
        const srcs = JSON.parse(img.dataset.srcs!), alts = JSON.parse(img.dataset.alts ?? '{}');
        if (srcs[value]) img.src = srcs[value];
        if (alts[value]) img.alt = alts[value];
      }
      shown.setAttribute('aria-labelledby', tab.id);
    } else {
      for (const t of tabs) { const p = pane(t); if (p) p.hidden = t !== tab; }
    }
    if (shown) {
      shown.classList.remove('pick-in');
      if (root.dataset.motion !== 'reduce') {
        void shown.offsetWidth; // start the fade again
        shown.classList.add('pick-in');
      }
    }
    if (focus) tab.focus();
  };

  tabs.forEach((tab, i) => tab.addEventListener('click', () => choose(i)));
  box.querySelector('[role="tablist"]')!.addEventListener('keydown', (e) => {
    const ev = e as KeyboardEvent;
    const now = tabs.findIndex((t) => t.getAttribute('aria-selected') === 'true');
    const n = tabs.length;
    const to = ev.key === 'ArrowRight' || ev.key === 'ArrowDown' ? (now + 1) % n
      : ev.key === 'ArrowLeft' || ev.key === 'ArrowUp' ? (now - 1 + n) % n
      : ev.key === 'Home' ? 0 : ev.key === 'End' ? n - 1 : -1;
    if (to < 0) return;
    ev.preventDefault();
    choose(to, true);
  });

  // The pictures behind the other tabs wait until someone reaches for the tabs; then they load, so a choice shows at once.
  const warm = () => {
    for (const img of $$<HTMLImageElement>('img[loading="lazy"]', box)) img.loading = 'eager';
    for (const img of $$<HTMLImageElement>('img[data-srcs]', box)) for (const src of Object.values<string>(JSON.parse(img.dataset.srcs!))) new Image().src = src;
  };
  const list = box.querySelector('[role="tablist"]')!;
  list.addEventListener('pointerenter', warm, { once: true });
  list.addEventListener('focusin', warm, { once: true });
}

export function initPickers() {
  $$('[data-picker]').forEach(picker);
}
