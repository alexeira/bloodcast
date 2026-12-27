/** What the scripts say. It is apart from the words of the page so the browser does not download those twice. */
const all = {
  en: {
    record: "Record", stop: "Stop", again: "Again", pause: "Pause", play: "Play",
    demo: "This is a take we made earlier. Press the drop to make yours.",
    recording: "Recording. Click things in the window.",
    first: "Press the drop first. Then this window is yours.",
    none: "No clicks, so there was nothing to zoom on. Go again and click something.",
    made: (clicks: number, zooms: number) => `${clicks} ${clicks === 1 ? "click" : "clicks"} became ${zooms} ${zooms === 1 ? "zoom" : "zooms"}. That was the whole edit.`,
    ship: "Ship it", shipped: "Shipped",
  },
  es: {
    record: "Grabar", stop: "Parar", again: "Otra vez", pause: "Pausar", play: "Reproducir",
    demo: "Esta toma la hicimos antes. Pulsa la gota para hacer la tuya.",
    recording: "Grabando. Haz clic en cosas de la ventana.",
    first: "Pulsa antes la gota. Luego la ventana es tuya.",
    none: "No hubo clics, así que no había nada que ampliar. Prueba otra vez y haz clic en algo.",
    made: (clicks: number, zooms: number) => `${clicks} ${clicks === 1 ? "clic se convirtió" : "clics se convirtieron"} en ${zooms} ${zooms === 1 ? "zoom" : "zooms"}. Esa fue toda la edición.`,
    ship: "Publicar", shipped: "Publicado",
  },
};
export const liveWords = (lang: string) => (lang === "es" ? all.es : all.en);
/** Numbers as the language writes them, with a decimal comma in Spanish. */
export const number = (n: number, lang: string, digits = 0) => n.toLocaleString(lang, { minimumFractionDigits: digits, maximumFractionDigits: 2 });
