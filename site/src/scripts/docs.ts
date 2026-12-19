// The documentation's page script: what every page shares (appearance, theme, the header's bat), folding parts on narrow
// screens, the outline that follows the reading, Copy on code blocks, and search over the language's index.
import { $, $$, initCommon } from './common';
import { initChrome } from './chrome';
import { initThemes } from './themes';
import { fold } from '../data/fold';

initCommon();
initChrome();
initThemes();

/* Folding parts (the pages' list, "On this page"): their button shows only where they fold. */
for (const fold of $$('[data-fold]')) {
  const button = $<HTMLButtonElement>('.fold-btn', fold)!;
  const set = (open: boolean) => {
    fold.toggleAttribute('data-open', open);
    button.setAttribute('aria-expanded', String(open));
  };
  button.addEventListener('click', () => set(!fold.hasAttribute('data-open')));
  // Choosing a link in the folded outline folds it again.
  $('.fold-body', fold)?.addEventListener('click', (e) => {
    if ((e.target as Element).closest('a') && getComputedStyle(button).display !== 'none') set(false);
  });
}

/* Each heading gets a link to itself. */
for (const h of $$<HTMLHeadingElement>('.prose h2[id], .prose h3[id]')) {
  const a = document.createElement('a');
  a.className = 'heading-link';
  a.href = `#${h.id}`;
  a.textContent = '#';
  a.setAttribute('aria-hidden', 'true');
  a.tabIndex = -1;
  h.append(a);
}

/* The outline marks the part being read. */
const tocLinks = $$<HTMLAnchorElement>('.toc a');
if (tocLinks.length) {
  const targets = tocLinks.map((a) => document.getElementById(decodeURIComponent(a.hash.slice(1)))).filter((el): el is HTMLElement => !!el);
  let frame = 0;
  const mark = () => {
    frame = 0;
    let current = targets[0];
    for (const t of targets) if (t.getBoundingClientRect().top < 140) current = t;
    for (const a of tocLinks) a.setAttribute('aria-current', String(a.hash === `#${current?.id}`));
  };
  addEventListener('scroll', () => { if (!frame) frame = requestAnimationFrame(mark); }, { passive: true });
  mark();
}

/* Copy on code blocks. */
document.addEventListener('click', async (e) => {
  const b = (e.target as Element).closest<HTMLButtonElement>('.copy-code');
  const pre = b?.parentElement?.querySelector('pre');
  if (!b || !pre) return;
  try { await navigator.clipboard.writeText(pre.innerText.replace(/\n$/, '')); } catch { return; }
  b.classList.add('done');
  const done = $('.cc-d', b);
  done?.removeAttribute('aria-hidden');
  setTimeout(() => { b.classList.remove('done'); done?.setAttribute('aria-hidden', 'true'); }, 1600);
});

/* Search: the index loads on the first focus; / focuses the field; ↑ ↓ choose, Enter opens, Esc closes. */
// x: the page's text as it reads (shown around a found word); w: the other words of a longer page, folded (src/data/docs-search.ts)
interface Hit { u: string; t: string; s: string; d: string; h: [string, string][]; x: string; w?: string }
const box = $('.dsearch');
const input = $<HTMLInputElement>('#dq');
if (box && input) {
  const pop = $('.dsearch-pop', box)!, list = $('#dq-list', box)!, none = $('.dsearch-none', box)!, status = $('#dq-status', box)!;
  let index: Promise<Hit[]> | undefined;
  let active = -1;
  const load = () => (index ??= fetch(box.dataset.index!).then((r) => r.json() as Promise<Hit[]>).catch(() => { index = undefined; return []; }));
  // Folding can change a text's length (Hindi drops its vowel signs, Korean splits its syllables), so places found in
  // the folded text are carried back to the text as written, one character at a time.
  const folded = (text: string) => {
    let f = '';
    const at: number[] = [];
    let i = 0;
    for (const c of text) {
      const g = fold(c);
      for (let k = 0; k < g.length; k++) at.push(i);
      f += g;
      i += c.length;
    }
    at.push(i);
    // the written text from the character holding folded place s to the end of the one holding e - 1
    const span = (s: number, e: number): [number, number] => {
      let j = e;
      while (j < f.length && at[j] === at[e - 1]) j++;
      return [at[s], at[j]];
    };
    return { f, at, span };
  };
  const esc = (s: string) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!);
  const highlight = (text: string, words: string[]) => {
    const { f, span } = folded(text);
    const marks: [number, number][] = [];
    for (const w of words) for (let i = f.indexOf(w); i !== -1 && marks.length < 12; i = f.indexOf(w, i + w.length)) marks.push(span(i, i + w.length));
    marks.sort((a, b) => a[0] - b[0]);
    let out = '', at = 0;
    for (const [s, e] of marks) { if (s < at) continue; out += esc(text.slice(at, s)) + `<mark>${esc(text.slice(s, e))}</mark>`; at = e; }
    return out + esc(text.slice(at));
  };
  // a short piece of the page around the first word found
  const snippet = (text: string, words: string[]) => {
    const { f, at: place } = folded(text);
    const at = Math.min(...words.map((w) => f.indexOf(w)).filter((i) => i >= 0));
    if (!Number.isFinite(at)) return '';
    const start = Math.max(0, place[at] - 50);
    return (start ? '…' : '') + text.slice(start, start + 160).trim() + (start + 160 < text.length ? '…' : '');
  };
  const options = () => $$<HTMLAnchorElement>('a', list);
  const choose = (i: number) => {
    const all = options();
    active = all.length ? (i + all.length) % all.length : -1;
    all.forEach((a, j) => a.setAttribute('aria-selected', String(j === active)));
    if (active >= 0) { input.setAttribute('aria-activedescendant', all[active].id); all[active].scrollIntoView({ block: 'nearest' }); }
    else input.removeAttribute('aria-activedescendant');
  };
  const close = () => {
    pop.hidden = true;
    input.setAttribute('aria-expanded', 'false');
    input.removeAttribute('aria-activedescendant');
    active = -1;
  };
  const run = async () => {
    const query = input.value.trim();
    const words = fold(query).split(/\s+/).filter(Boolean);
    if (!words.length) { close(); list.replaceChildren(); status.textContent = ''; return; }
    const pages = await load();
    if (input.value.trim() !== query) return;
    const scored: { p: Hit; score: number; part?: [string, string] }[] = [];
    for (const p of pages) {
      const title = fold(p.t), desc = fold(p.d), text = fold(p.w ? `${p.x} ${p.w}` : p.x);
      // the page's address in English ("splits", "claude accounts"), so the app's English names find a page in every language
      const slug = p.u.replace(/^.*\/docs\//, '').replace(/\/$/, '').replace(/-/g, ' ');
      let score = 0, part: [string, string] | undefined;
      for (const w of words) {
        let s = 0;
        if (title.includes(w)) s += title.startsWith(w) ? 14 : 10;
        if (slug.includes(w)) s += 2;
        const heading = p.h.find(([t]) => fold(t).includes(w));
        if (heading) { s += 6; part ??= heading; }
        if (desc.includes(w)) s += 4;
        if (text.includes(w)) s += 1 + Math.min(3, text.split(w).length - 2);
        if (!s) { score = 0; break; } // every word must be found
        score += s;
      }
      if (score) scored.push({ p, score, part });
    }
    scored.sort((a, b) => b.score - a.score);
    const top = scored.slice(0, 8);
    list.replaceChildren(...top.map(({ p, part }, i) => {
      const a = document.createElement('a');
      a.id = `dq-${i}`;
      a.setAttribute('role', 'option');
      a.setAttribute('aria-selected', 'false');
      a.href = part ? `${p.u}#${part[1]}` : p.u;
      const where = [p.s, part?.[0]].filter(Boolean).join(' › ');
      const piece = snippet(p.x, words) || p.d;
      a.innerHTML = `<b>${highlight(p.t, words)}</b>${where ? `<small>${esc(where)}</small>` : ''}<span>${highlight(piece, words)}</span>`;
      a.tabIndex = -1;
      return a;
    }));
    none.hidden = top.length > 0;
    none.textContent = top.length ? '' : box.dataset.none!.replace('{query}', query);
    status.textContent = top.length ? box.dataset.count!.replace('{count}', String(top.length)) : none.textContent;
    pop.hidden = false;
    input.setAttribute('aria-expanded', String(top.length > 0));
    choose(top.length ? 0 : -1);
  };
  input.addEventListener('focus', () => { load(); if (input.value.trim()) run(); }, { passive: true });
  input.addEventListener('input', run);
  input.addEventListener('keydown', (e) => {
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
      if (pop.hidden) { run(); return; }
      choose(active + (e.key === 'ArrowDown' ? 1 : -1));
      e.preventDefault();
    } else if (e.key === 'Enter') {
      const a = options()[active];
      if (a && !pop.hidden) { e.preventDefault(); location.href = a.href; }
    } else if (e.key === 'Escape') {
      if (!pop.hidden) { close(); e.preventDefault(); } else if (input.value) { input.value = ''; run(); e.preventDefault(); } else input.blur();
    }
  });
  list.addEventListener('mousemove', (e) => {
    const a = (e.target as Element).closest('a');
    if (a) choose(options().indexOf(a as HTMLAnchorElement));
  });
  document.addEventListener('pointerdown', (e) => { if (!box.contains(e.target as Node)) close(); });
  input.addEventListener('blur', () => setTimeout(() => { if (!box.contains(document.activeElement)) close(); }, 120));
  // "/" anywhere but in a field puts the cursor in the search.
  document.addEventListener('keydown', (e) => {
    if (e.key !== '/' || e.metaKey || e.ctrlKey || e.altKey) return;
    const t = e.target as HTMLElement;
    if (t.closest('input, textarea, select, [contenteditable=""], [contenteditable="true"]')) return;
    e.preventDefault();
    input.focus();
    input.select();
  });
}
