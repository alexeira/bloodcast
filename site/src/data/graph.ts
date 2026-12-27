import { DESCRIPTION, DMG, LATEST, QUESTIONS, REPO, SITE, TITLE, VERSION, WHAT, WINDOWS_ZIP } from "./app.ts";

const APP = `${SITE}/#app`;
const AUTHOR = `${SITE}/#author`;

export const site = { "@type": "WebSite", "@id": `${SITE}/#site`, url: `${SITE}/`, name: "Bloodcast", description: DESCRIPTION, inLanguage: "en", publisher: { "@id": AUTHOR } };
export const author = { "@type": "Person", "@id": AUTHOR, name: "Alexeira", url: "https://alexeira.com", sameAs: ["https://github.com/alexeira"] };

export const app = {
  "@type": "SoftwareApplication",
  "@id": APP,
  name: "Bloodcast",
  url: `${SITE}/`,
  description: WHAT,
  applicationCategory: "MultimediaApplication",
  applicationSubCategory: "Screen recorder",
  operatingSystem: "macOS 15 or later on Apple Silicon, Windows 11 64-bit",
  softwareVersion: VERSION,
  releaseNotes: `${SITE}/changelog/`,
  downloadUrl: [DMG, WINDOWS_ZIP],
  installUrl: LATEST.replace("/download", ""),
  license: "https://opensource.org/license/mit",
  isAccessibleForFree: true,
  offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
  image: `${SITE}/og.png`,
  screenshot: `${SITE}/editor.png`,
  sameAs: [REPO],
  author: { "@id": AUTHOR },
  featureList: [
    "Automatic zoom that follows the pointer on each burst of clicks",
    "Records a screen, a window or an area at up to 60 fps",
    "Records camera, microphone and computer sound in separate files",
    "Captions from your voice, transcribed on your own computer",
    "Cuts, speeds from 0.25x to 16x, titles and crop that never change the recording",
    "MCP server so AI agents can edit recordings",
    "Exports MP4 in H.265 or H.264 from 720p to 4K",
  ],
};

export const page = { "@type": "WebPage", "@id": `${SITE}/#page`, url: `${SITE}/`, name: TITLE, isPartOf: { "@id": `${SITE}/#site` }, about: { "@id": APP }, primaryImageOfPage: `${SITE}/og.png` };

export const questions = {
  "@type": "FAQPage",
  "@id": `${SITE}/#questions`,
  mainEntity: QUESTIONS.map(({ q, a }) => ({ "@type": "Question", name: q, acceptedAnswer: { "@type": "Answer", text: a } })),
};

export const trail = (name: string, path: string) => ({
  "@type": "BreadcrumbList",
  itemListElement: [
    { "@type": "ListItem", position: 1, name: "Bloodcast", item: `${SITE}/` },
    { "@type": "ListItem", position: 2, name, item: `${SITE}${path}` },
  ],
});
export const article = (headline: string, description: string, path: string) => ({
  "@type": "TechArticle", headline, description, url: `${SITE}${path}`, inLanguage: "en", about: { "@id": APP }, author: { "@id": AUTHOR }, image: `${SITE}/og.png`,
});
