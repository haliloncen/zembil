// The trailer's facade: nothing from YouTube until the click; then its privacy-enhanced player takes the poster's place.
function trailer() {
  document.addEventListener('click', (e) => {
    const link = (e.target as Element).closest<HTMLAnchorElement>('.yt-play');
    const box = link?.closest<HTMLElement>('.yt');
    // a click with a modifier or another button opens the video's page, as a link does
    if (!link || !box?.dataset.embed || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey || e.button !== 0) return;
    e.preventDefault();
    const frame = document.createElement('iframe');
    frame.src = box.dataset.embed;
    frame.title = box.dataset.title ?? '';
    frame.allow = 'autoplay; encrypted-media; picture-in-picture; fullscreen';
    frame.allowFullscreen = true;
    frame.referrerPolicy = 'strict-origin-when-cross-origin';
    box.classList.add('playing');
    box.replaceChildren(frame);
    frame.focus();
  });
}

export function initFeatures() {
  trailer();
}
