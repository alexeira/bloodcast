import { en } from "./en.ts";
import { es } from "./es.ts";

const all = { en, es };
export type Lang = keyof typeof all;
export type Words = typeof en;

export const langOf = (locale: string | undefined): Lang => (locale === "es" ? "es" : "en");
export const homeOf = (lang: Lang) => (lang === "en" ? "/" : `/${lang}/`);
export const wordsOf = (lang: Lang): Words => all[lang];
