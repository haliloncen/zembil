// The header's bat and the footer's basket: shared by the homepage and the documentation.
import { $ } from './common';

export function initChrome() {
  // The bat under the header flies up out of the pointer's way, so that it never covers what you point at.
  const bat = $('#head-bat');
  if (bat && matchMedia('(hover: hover) and (pointer: fine)').matches) {
    let frame = 0, px = 0, py = 0;
    addEventListener('pointermove', (e) => {
      px = e.clientX; py = e.clientY;
      if (frame) return;
      frame = requestAnimationFrame(() => {
        frame = 0;
        const r = bat.getBoundingClientRect(), near = Math.hypot(px - (r.left + r.width / 2), py - (r.top + r.height / 2)) < 90;
        if (near !== bat.classList.contains('up')) bat.classList.toggle('up', near);
      });
    }, { passive: true });
  }
  // The bat dozes while the page is still and wakes when you scroll.
  if (bat) {
    const m = $<SVGElement>('.mascot', bat)!;
    let rest = 0;
    addEventListener('scroll', () => {
      if (m.dataset.mood !== 'busy') m.dataset.mood = 'busy';
      clearTimeout(rest);
      rest = window.setTimeout(() => (m.dataset.mood = 'idle'), 900);
    }, { passive: true });
  }

  // The basket comes down once and stays.
  const stage = $('#dev-stage');
  stage?.addEventListener('shown', () => stage.classList.add('came'), { once: true });
}
