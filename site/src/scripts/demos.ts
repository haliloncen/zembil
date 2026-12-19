// What still moves on the homepage, and only while it can be seen: the turning "hello" of the languages section and
// real screen recordings, once there are any. Each wakes up only while it is on screen ("shown"/"hidden" come from the
// observer in common.ts), and none of them runs under reduced motion. The app itself is shown by its own pictures.
import { $, $$, root, reduced, onMotion, Timers } from './common';

export const snap = () => root.classList.contains('snap');

/** Run `tick` every `ms` while `el` is on screen and the tab is visible, never under reduced motion,
 *  also when Reduce Motion is turned on while the page is open. */
export function whileShown(el: HTMLElement, ms: number, tick: () => void, timers = new Timers()) {
  const run = () => {
    timers.clear();
    if (el.classList.contains('alive') && !document.hidden && !reduced() && !snap()) timers.every(ms, tick);
  };
  el.addEventListener('shown', run);
  el.addEventListener('hidden', () => timers.clear());
  document.addEventListener('visibilitychange', run);
  onMotion(run);
  return timers;
}

/* "hello" in every language, turning while it is seen */
function hello() {
  const el = $('#hello');
  if (!el) return;
  const words = $$('span', el);
  let i = Math.max(0, words.findIndex((w) => w.classList.contains('on')));
  whileShown(el, 1700, () => {
    const prev = words[i];
    prev.classList.remove('on'); prev.classList.add('out');
    setTimeout(() => prev.classList.remove('out'), 700);
    i = (i + 1) % words.length;
    words[i].classList.add('on');
  });
}

/* real recordings play only while seen, and not at all under reduced motion (then they get controls) */
function recordings() {
  for (const fig of $$('.rec')) {
    const v = $<HTMLVideoElement>('video', fig)!;
    if (reduced()) { v.controls = true; continue; }
    fig.addEventListener('shown', () => { v.play().catch(() => { v.controls = true; }); });
    fig.addEventListener('hidden', () => v.pause());
  }
}

export function initDemos() {
  recordings();
  hello();
}
