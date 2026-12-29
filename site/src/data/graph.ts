import film from "../assets/editor.mp4";
import { homeOf, wordsOf, type Lang } from "../words/index.ts";
import { DEB, DMG, REPO, SITE, VERSION, WINDOWS_ZIP } from "./app.ts";

const APP = `${SITE}/#app`;
const AUTHOR = `${SITE}/#author`;

export const author = { "@type": "Person", "@id": AUTHOR, name: "Alexeira", url: "https://alexeira.com", sameAs: ["https://github.com/alexeira"] };

/** The app is one thing with one `@id`, told in the language of each page. */
export function homeGraph(lang: Lang) {
  const t = wordsOf(lang);
  const url = SITE + homeOf(lang);
  return [
    { "@type": "WebSite", "@id": `${SITE}/#site`, url: `${SITE}/`, name: "Bloodcast", inLanguage: ["en", "es"], publisher: { "@id": AUTHOR } },
    { "@type": "WebPage", "@id": `${url}#page`, url, name: t.title, description: t.description, inLanguage: lang, isPartOf: { "@id": `${SITE}/#site` }, about: { "@id": APP }, primaryImageOfPage: SITE + t.picture.file },
    {
      "@type": "SoftwareApplication",
      "@id": APP,
      name: "Bloodcast",
      url: `${SITE}/`,
      description: t.what.answer,
      applicationCategory: "MultimediaApplication",
      applicationSubCategory: t.graph.category,
      operatingSystem: t.graph.systems,
      softwareVersion: VERSION,
      releaseNotes: `${SITE}/changelog/`,
      downloadUrl: [DMG, WINDOWS_ZIP, DEB],
      installUrl: `${REPO}/releases/latest`,
      license: "https://opensource.org/license/mit",
      isAccessibleForFree: true,
      offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
      image: SITE + t.picture.file,
      screenshot: `${SITE}/editor.png`,
      sameAs: [REPO],
      author: { "@id": AUTHOR },
      featureList: t.graph.features,
    },
    {
      "@type": "VideoObject",
      "@id": `${SITE}/#film`,
      name: t.editor.title,
      description: t.editor.alt,
      thumbnailUrl: `${SITE}/editor.png`,
      contentUrl: SITE + film,
      uploadDate: "2026-12-27T00:00:00Z",
      duration: "PT24S",
      about: { "@id": APP },
    },
    {
      "@type": "FAQPage",
      "@id": `${url}#questions`,
      inLanguage: lang,
      mainEntity: t.questions.list.map(({ q, a }) => ({ "@type": "Question", name: q, acceptedAnswer: { "@type": "Answer", text: a } })),
    },
    author,
  ];
}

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
