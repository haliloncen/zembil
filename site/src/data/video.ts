// The product trailer on YouTube (see README, "The trailer").
//
// While `youtubeId` is null the homepage has no trailer at all. Once it is set, the top of the homepage (the hero, under
// the download button; src/components/Trailer.astro) shows our own poster and a Play button; nothing is asked of
// YouTube until the visitor clicks it. The click puts a youtube-nocookie.com player in the poster's place
// (src/scripts/features.ts, `trailer`). Without scripts the button is a plain link to the video on YouTube.

export interface Trailer {
  /** The video's id on YouTube (the 11 characters after `watch?v=`), or null while there is none. */
  youtubeId: string | null;
  /** Versions in other languages, by the site's language path (`tr`, `de`, …). Pages in a language without its own
   *  version show the English one and say that it is in English. */
  localized: Partial<Record<string, string>>;
  /** Our own still from the film, 16:9, under public/ (1920 × 1080 or 1280 × 720, JPEG or WebP, under 200 KB). Left out
   *  of the page while the file is not there. */
  poster: string;
  /** The film's length as people read it, "1:24". Shown on the button when set. */
  duration?: string;
}

export const trailer: Trailer = {
  youtubeId: 'zrhinnRofz4',
  localized: {},
  poster: '/img/trailer-poster.jpg',
  duration: '1:07',
};

const validId = /^[\w-]{11}$/;

/** The video a page in `lang` shows, and whether it is that language's own; null while there is no trailer. */
export function trailerFor(lang: string, config: Trailer = trailer): { id: string; own: boolean } | null {
  const own = config.localized[lang];
  const id = own ?? config.youtubeId;
  if (!id) return null;
  if (!validId.test(id)) throw new Error(`src/data/video.ts: "${id}" is not a YouTube video id (11 letters, digits, - or _)`);
  return { id, own: Boolean(own) || lang === 'en' };
}

/** The player's address: YouTube's privacy-enhanced host, started by the click that asked for it. */
export const embedSrc = (id: string, lang: string) =>
  `https://www.youtube-nocookie.com/embed/${encodeURIComponent(id)}?autoplay=1&rel=0&playsinline=1&hl=${encodeURIComponent(lang)}`;

/** The video's own page on YouTube: where the link goes without scripts, and "Watch on YouTube". */
export const watchHref = (id: string) => `https://www.youtube.com/watch?v=${encodeURIComponent(id)}`;
