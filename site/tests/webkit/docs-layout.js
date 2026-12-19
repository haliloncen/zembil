// A docs page at the width it was opened with: nothing sticks out sideways, the header's controls stay inside its bar,
// and the pages' list folds behind its Menu button where the sidebar does not fit.
const name = (s) => `${innerWidth}px ${location.pathname}: ${s}`;
const vw = document.documentElement.clientWidth;

// Every element ends inside the window, except inside boxes that scroll on their own (code, tables, the lists).
const scrolls = (el) => { for (let p = el.parentElement; p; p = p.parentElement) { const o = getComputedStyle(p).overflowX; if (o === 'auto' || o === 'scroll') return true; } return false; };
const out = [...document.querySelectorAll('.docs *, .top .bar *, .foot *')].filter((el) => {
  if (el.closest('.sr, .defs, [hidden], .langs, .dsearch-pop') || scrolls(el)) return false;
  const r = box(el);
  if (!r.width || !r.height || getComputedStyle(el).visibility === 'hidden') return false;
  return r.right > vw + 0.5 || r.left < -0.5;
});
check(name('nothing sticks out sideways'), out.length === 0,
  out.slice(0, 5).map((el) => `${el.tagName.toLowerCase()}.${el.className} ${Math.round(box(el).left)}–${Math.round(box(el).right)}`).join(', ') + ` (window ${vw})`);
check(name('the page does not scroll sideways'), document.documentElement.scrollWidth <= vw + 1, `scroll width ${document.documentElement.scrollWidth}, window ${vw}`);

// The header's controls are inside its bar and do not overlap.
const bar = box($('.top .bar'));
const tools = [...document.querySelectorAll('.top .bar .brand, .top .tools > *')].filter((el) => box(el).width > 0);
check(name("the header's controls stay inside its bar"), tools.every((el) => box(el).left >= bar.left - 0.5 && box(el).right <= bar.right + 0.5),
  tools.map((el) => `${el.className} ${Math.round(box(el).left)}–${Math.round(box(el).right)}`).join(', ') + ` | bar ${Math.round(bar.left)}–${Math.round(bar.right)}`);
const overlap = tools.some((a, i) => tools.some((b, j) => j > i && box(a).right > box(b).left + 0.5 && box(b).right > box(a).left + 0.5));
check(name("the header's controls do not overlap"), !overlap, tools.map((el) => `${el.className} ${Math.round(box(el).left)}–${Math.round(box(el).right)}`).join(', '));
// a way into the docs is always in the header
const links = $('.top .links'), docsBtn = $('.top .docs-btn');
check(name('the header leads to the docs'), (getComputedStyle(links).display !== 'none' && links.querySelector('a[aria-current="page"]')) || (docsBtn && box(docsBtn).width > 0),
  `links ${getComputedStyle(links).display}, button ${docsBtn && box(docsBtn).width}`);

// The pages' list: open beside the page on wide screens, behind Menu on narrow ones (and Menu opens it).
const list = $('#dnav-list'), menu = $('.dnav .fold-btn');
if (innerWidth > 900) {
  check(name('the pages are listed beside the text'), box(list).height > 0 && getComputedStyle(menu).display === 'none' && box($('.dside')).right <= box($('.doc')).left,
    `list ${box(list).height}, menu ${getComputedStyle(menu).display}`);
} else {
  check(name('the pages fold behind Menu'), box(list).height === 0 && box(menu).width > 0, `list ${box(list).height}, menu ${box(menu).width}`);
  menu.click();
  await sleep(50);
  check(name('Menu opens the pages'), box(list).height > 0 && menu.getAttribute('aria-expanded') === 'true', `list ${box(list).height}, expanded ${menu.getAttribute('aria-expanded')}`);
  const wide = [...list.querySelectorAll('a')].filter((a) => box(a).right > vw + 0.5);
  check(name('the open list fits'), wide.length === 0, wide.map((a) => a.textContent).join(', '));
  menu.click();
}

// The sidebar and the title start below the header; the "not translated yet" notice, when there is one, sits between
// the header and the title without covering either.
const note = $('.untranslated');
check(name('the page starts below the header'), box($('.dside')).top >= bar.bottom - 0.5 && box($('.doc-title')).top >= bar.bottom,
  `sidebar ${Math.round(box($('.dside')).top)}, title ${Math.round(box($('.doc-title')).top)}, header ends ${Math.round(bar.bottom)}`);
if (note) check(name('the notice is between the header and the title'), box(note).top >= bar.bottom && box(note).bottom <= box($('.doc-title')).top,
  `notice ${Math.round(box(note).top)}–${Math.round(box(note).bottom)}, header ends ${Math.round(bar.bottom)}, title ${Math.round(box($('.doc-title')).top)}`);
check(name('a page in another language says when it shows the English text'), !!note === (document.querySelector('article.doc')?.lang === 'en'), `notice ${!!note}`);
