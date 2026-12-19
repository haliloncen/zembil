// The app's own pictures on the homepage (PICTURES.md): which file a page shows, and its size. A picture with the app's
// words is drawn once per language (`/img/<set>/<lang>/<id>.webp`), one without words once for all (`/img/<set>/<id>.webp`).
// `home` is the homepage's set, `docs` the documentation's, reused where it shows exactly what a section needs.
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { imageSize } from './image-size';

export type PictureSet = 'home' | 'docs';

export interface Picture {
  /** Address of the dark picture (the app's default look). */
  src: string;
  /** Address of the light one, when the app drew one: light pages show it instead. */
  light?: string;
  /** Pixel size; pictures are drawn at 2x, so a page shows them at half of it. */
  width: number;
  height: number;
}

// The build runs in site/, so public/ is found from the working directory.
const file = (src: string) => join(process.cwd(), 'public', src);

/** The picture `id` for a page in `lang`: its own language's, else the one without words, else the English one. */
export function picture(id: string, lang: string, set: PictureSet = 'home'): Picture {
  const base = `/img/${set}`;
  const src = [`${base}/${lang}/${id}.webp`, `${base}/${id}.webp`, `${base}/en/${id}.webp`].find((s) => existsSync(file(s)));
  if (!src) throw new Error(`No picture ${set}/${id} for ${lang}: draw it (PICTURES.md)`);
  const light = src.replace(/\.webp$/, '.light.webp');
  const [width, height] = imageSize(file(src));
  return { src, light: existsSync(file(light)) ? light : undefined, width, height };
}

/** Whether a picture has no words: one file for every language. */
export const shared = (id: string, set: PictureSet = 'home') => existsSync(file(`/img/${set}/${id}.webp`));
