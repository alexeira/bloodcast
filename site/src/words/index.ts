import { en } from "./en.ts";
import { es } from "./es.ts";

const all = { en, es };
export type Lang = keyof typeof all;
export type Words = typeof en;

export const langOf = (locale: string | undefined): Lang => (locale === "es" ? "es" : "en");
export const homeOf = (lang: Lang) => (lang === "en" ? "/" : `/${lang}/`);
/** The address in `lang` of a page that is in every language. `path` is its address in any of them. */
export const pathIn = (lang: Lang, path: string) => homeOf(lang) + path.replace(/^\/(es\/)?/, "");
export const wordsOf = (lang: Lang): Words => all[lang];
