import sitemap from "@astrojs/sitemap";
import { defineConfig } from "astro/config";

export default defineConfig({
  site: "https://bloodcast.alexeira.com",
  trailingSlash: "always",
  integrations: [sitemap()],
  markdown: { syntaxHighlight: false },
  build: { inlineStylesheets: "always" },
  // The changelog, the guide for agents and the pictures are the ones of the app, one folder up.
  vite: { server: { fs: { allow: [".."] } } },
});
