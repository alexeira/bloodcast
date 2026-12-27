import sitemap from "@astrojs/sitemap";
import { defineConfig } from "astro/config";
import { ink } from "./src/data/ink.mjs";

export default defineConfig({
  site: "https://bloodcast.alexeira.com",
  trailingSlash: "always",
  i18n: { locales: ["en", "es"], defaultLocale: "en" },
  integrations: [sitemap({ i18n: { defaultLocale: "en", locales: { en: "en", es: "es" } } })],
  markdown: { shikiConfig: { theme: ink } },
  build: { inlineStylesheets: "always" },
  // The changelog, the guide for agents and the pictures are the ones of the app, one folder up.
  vite: { server: { fs: { allow: [".."] } } },
});
