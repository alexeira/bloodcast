import { defineCollection } from "astro:content";
import { glob } from "astro/loaders";

export const collections = {
  app: defineCollection({ loader: glob({ pattern: ["docs/agents.md", "CHANGELOG.md", "site/src/words/changelog.es.md"], base: "..", generateId: ({ entry }) => entry.replace(/^.*\/|\.md$/g, "").toLowerCase() }) }),
};
