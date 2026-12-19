// Terminal themes as colour moods: the panel and every mini terminal take the theme, the page's lights its colours.
import { themes, themeVars, type Theme } from '../data/themes';
import { $$, root } from './common';

const aliases: Record<string, string> = { 'gruvbox-light': 'gacik', kagit: 'kagit', gun: 'gun', catppuccin: 'mocha', rose: 'rose', 'rosé': 'rose', tokyo: 'tokyo' };

export const themeNames = () => themes.map((t) => t.id);

export function findTheme(id: string): Theme | undefined {
  return themes.find((t) => t.id === (aliases[id] ?? id));
}

// The theme the visitor chose, or null while the page wears its own: Wombat when dark, Gün when light.
let chosen: string | null = null;
export const chosenTheme = () => chosen;
export const shownTheme = () => chosen ?? (root.dataset.appearance === 'light' ? 'gun' : 'wombat');

function mark() {
  const id = shownTheme();
  for (const b of $$('[data-theme-id]')) b.setAttribute('aria-pressed', String(b.dataset.themeId === id));
}

export function applyTheme(id: string, store = true): boolean {
  const theme = findTheme(id);
  if (!theme) return false;
  const vars = themeVars(theme) + `;--t-dark:${theme.dark ? 1 : 0}`;
  for (const el of $$('.term-theme')) el.setAttribute('style', vars);
  root.style.setProperty('--m1', theme.ansi[6]);
  root.style.setProperty('--m2', theme.ansi[4]);
  root.style.setProperty('--m3', theme.ansi[5]);
  chosen = theme.id;
  mark();
  document.dispatchEvent(new CustomEvent('zembil:theme', { detail: theme }));
  if (store) try { localStorage.setItem('zembil.theme', theme.id); } catch { /* private mode */ }
  return true;
}

/** Back to no choice: the page's own theme for its appearance. What is stored does not change. */
export function clearTheme() {
  chosen = null;
  for (const el of $$('.term-theme')) el.removeAttribute('style');
  for (const name of ['--m1', '--m2', '--m3']) root.style.removeProperty(name);
  mark();
  document.dispatchEvent(new CustomEvent('zembil:theme', { detail: null }));
}

/** Put back what `chosenTheme()` returned earlier. */
export function restoreTheme(id: string | null) {
  if (id) applyTheme(id, false); else clearTheme();
}

export function initThemes() {
  let stored: string | null = null;
  try { stored = localStorage.getItem('zembil.theme'); } catch { /* private mode */ }
  if (stored && findTheme(stored)) applyTheme(stored, false); else mark();
  // With no choice the marked tile follows the appearance.
  new MutationObserver(() => { if (!chosen) mark(); }).observe(root, { attributes: true, attributeFilter: ['data-appearance'] });
  document.addEventListener('click', (e) => {
    const b = (e.target as Element).closest<HTMLElement>('[data-theme-id]');
    if (b) applyTheme(b.dataset.themeId!);
  });
}
