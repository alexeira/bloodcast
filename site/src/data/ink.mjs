/** The colours of the app for code, as a theme of Shiki. */
const paint = (scope, foreground) => ({ scope, settings: { foreground } });

export const ink = {
  name: "bloodcast",
  type: /** @type {const} */ ("dark"),
  colors: { "editor.background": "#151413", "editor.foreground": "#f2f2f2" },
  settings: [
    { settings: { background: "#151413", foreground: "#f2f2f2" } },
    paint(["comment"], "#8a8a8a"),
    paint(["string", "constant.character.escape"], "#edece7"),
    paint(["entity.name.command", "entity.name.function", "support.function", "support.type.property-name"], "#f4475f"),
    paint(["constant.other.option", "constant.numeric", "constant.language", "variable"], "#e8a33d"),
    paint(["keyword.operator", "punctuation", "meta.structure"], "#a2a2a2"),
  ],
};
