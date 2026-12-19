// The documentation's pages: src/content/docs/<lang>/<slug>.md. What the frontmatter holds is in README, "Documentation".
import { defineCollection } from 'astro:content';
import { glob } from 'astro/loaders';
import { z } from 'astro/zod';

const docs = defineCollection({
  loader: glob({ pattern: '*/*.md', base: './src/content/docs' }),
  schema: z.object({
    /** The page's heading and the first part of its <title>. */
    title: z.string(),
    /** One sentence under the heading; also the description for search engines and the docs home. */
    description: z.string(),
    /** A section of src/data/docs.ts (`start`, `terminal`, …); the docs home has "home". */
    section: z.string(),
    /** Its place in the section, smallest first. */
    order: z.number(),
    /** Still being written: the page says so and is kept out of search engines. */
    draft: z.boolean().optional(),
  }),
});

export const collections = { docs };
