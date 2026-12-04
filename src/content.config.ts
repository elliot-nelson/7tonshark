import { defineCollection, z } from "astro:content";
import { glob } from "astro/loaders";

const posts = defineCollection({
	// Folder-per-post: src/content/posts/<slug>/index.md (+ co-located images)
	// Loose src/content/posts/<slug>.md also works.
	loader: glob({ pattern: "**/*.{md,mdx}", base: "./src/content/posts" }),
	schema: ({ image }) =>
		z.object({
			title: z.string(),
			date: z.coerce.date(),
			tags: z.array(z.string()).default([]),
			description: z.string().optional(),
			// Social preview (og:image): a PNG/JPG next to the post, e.g. ./card.png
			cardImage: image().optional(),
			draft: z.boolean().default(false),
		}),
});

export const collections = { posts };
