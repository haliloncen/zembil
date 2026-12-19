// Geometry at the width the page was opened with: no section sticks out sideways, the pickers' tabs wrap inside the
// page and keep their words whole, every picture of the app fits its place, and the brew command breaks only between
// its parts.
const name = (s) => `${innerWidth}px ${document.documentElement.lang}: ${s}`;

const parts = [...document.querySelectorAll('.brew-line .w')];
check(name('the brew command breaks only between its parts'), parts.length === 6 && parts.every((w) => w.getClientRects().length === 1),
  parts.map((w) => `${w.textContent}:${w.getClientRects().length}`).join(' '));

// What a clipping box holds is measured by that box (the tab strip's picture is wider than its card on purpose).
const clips = (el) => ['hidden', 'clip', 'auto', 'scroll'].includes(getComputedStyle(el).overflowX);
const sections = [...document.querySelectorAll('main > section')];
check(name('every section is there'), sections.length >= 17, `${sections.length} sections`);
for (const section of sections) {
  const out = [];
  for (const el of section.querySelectorAll('*')) {
    if (!el.getClientRects().length || el.closest('svg') && el.tagName.toLowerCase() !== 'svg') continue;
    let p = el.parentElement, clipped = false;
    while (p && p !== section) { if (clips(p)) { clipped = true; break; } p = p.parentElement; }
    if (clipped) continue;
    const b = box(el);
    if (b.width && (b.left < -0.5 || b.right > innerWidth + 0.5)) out.push(`${el.tagName.toLowerCase()}.${[...el.classList].join('.')} ${Math.round(b.left)}–${Math.round(b.right)}`);
  }
  check(name(`#${section.id || section.className}: nothing sticks out sideways`), out.length === 0, out.slice(0, 5).join(', '));
}

for (const list of document.querySelectorAll('.pick-tabs')) {
  const id = list.closest('[data-picker]').dataset.picker, l = box(list);
  const cut = [...list.children].filter((t) => t.scrollWidth > t.clientWidth + 1 || box(t).right > l.right + 0.5 || box(t).left < l.left - 0.5);
  check(name(`${id}: the tabs fit in the page and keep their words whole`), l.left >= -0.5 && l.right <= innerWidth + 0.5 && cut.length === 0,
    `tabs ${Math.round(l.left)}–${Math.round(l.right)}; cut: ${cut.map((t) => t.textContent.trim()).join(', ')}`);
}

const wide = [...document.querySelectorAll('img.app-pic')].filter((img) => img.getClientRects().length && !img.closest('.strip-shot'))
  .filter((img) => box(img).width > box(img.parentElement).width + 0.5 || box(img).right > innerWidth + 0.5 || box(img).left < -0.5);
check(name('every picture of the app fits its place'), wide.length === 0, wide.map((img) => `${img.dataset.pic} ${Math.round(box(img).width)}`).join(', '));
const big = [...document.querySelectorAll('img.app-pic')].filter((img) => img.getClientRects().length && box(img).width > Number(img.getAttribute('width')) + 0.5);
check(name('no picture is drawn larger than its pixels allow'), big.length === 0, big.map((img) => `${img.dataset.pic} ${Math.round(box(img).width)} > ${img.getAttribute('width')}`).join(', '));

// the trailer at the top of the page: as wide as its place, the poster filling it at 16:9, the Play button in its
// middle and the note under it inside the page
const yt = $('#trailer .yt');
if (yt) {
  const v = box(yt), play = box($('#trailer .yt-btn')), poster = $('#trailer .yt-poster'), note = box($('#trailer .yt-note'));
  const p = poster ? box(poster) : v;
  check(name('the trailer fits the page, 16:9'), v.left >= -0.5 && v.right <= innerWidth + 0.5 && v.width > 0 && Math.abs(v.width / v.height - 16 / 9) < 0.02, `${Math.round(v.left)}–${Math.round(v.right)}, ${Math.round(v.width)}x${Math.round(v.height)}`);
  check(name('the poster fills the trailer'), Math.abs(p.width - v.width) < 1 && Math.abs(p.height - v.height) < 1, `${Math.round(p.width)}x${Math.round(p.height)}`);
  const dx = play.left + play.width / 2 - (v.left + v.width / 2), dy = play.top + play.height / 2 - (v.top + v.height / 2);
  check(name('the Play button is in the middle of the trailer'), Math.abs(dx) < 3 && Math.abs(dy) < v.height * 0.12, `${dx.toFixed(1)}, ${dy.toFixed(1)}`);
  check(name('the trailer\'s note is under it, inside the page'), note.top >= v.bottom - 0.5 && note.left >= -0.5 && note.right <= innerWidth + 0.5, `${Math.round(note.top)} ${Math.round(note.left)}–${Math.round(note.right)}`);
  // on a computer's screen the Play button and its label show without scrolling (hero.css, --above); a phone scrolls
  if (innerWidth > 640 && scrollY === 0) {
    const label = box($('#trailer .yt-label'));
    check(name(`${innerWidth}x${innerHeight}: Play and its label are on the first screen`), play.top >= 0 && play.bottom <= innerHeight && label.bottom <= innerHeight,
      `button ${Math.round(play.top)}–${Math.round(play.bottom)}, label to ${Math.round(label.bottom)}, screen ${innerHeight}`);
  }
}
