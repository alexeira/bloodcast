import changelog from "../../../CHANGELOG.md?raw";

export const SITE = "https://bloodcast.alexeira.com";
export const REPO = "https://github.com/alexeira/bloodcast";
export const SPONSOR = "https://github.com/sponsors/alexeira";
export const WALLBIT = "$alexander-pincheira";
export const LATEST = `${REPO}/releases/latest/download`;
export const VERSION = changelog.match(/^## (\S+)/m)![1];

export const INSTALL = "curl -fsSL https://raw.githubusercontent.com/alexeira/bloodcast/main/install.sh | sh";
/** The same, broken where a person would. */
export const INSTALL_LINES = INSTALL.replace(" https", " \\\n  https").replace(" | sh", " \\\n  | sh");
export const INSTALL_WINDOWS = "irm https://raw.githubusercontent.com/alexeira/bloodcast/main/install.ps1 | iex";
export const INSTALL_WINDOWS_LINES = INSTALL_WINDOWS.replace(" https", " `\n  https").replace(" | iex", " |\n  iex");
export const DMG = `${LATEST}/Bloodcast.dmg`;
export const WINDOWS_ZIP = `${LATEST}/Bloodcast-windows.zip`;
export const DEB = `${LATEST}/bloodcast_amd64.deb`;

const BINARY = "/Applications/Bloodcast.app/Contents/MacOS/Bloodcast";
export const CONNECT = [
  { name: "Claude Code", code: `claude mcp add --scope user bloodcast -- ${BINARY} mcp` },
  { name: "Codex", code: `codex mcp add bloodcast -- ${BINARY} mcp` },
  { name: "Gemini", code: `gemini mcp add --scope user bloodcast ${BINARY} mcp` },
  { name: "OpenCode", code: `opencode mcp add --global bloodcast -- ${BINARY} mcp` },
  { name: "", code: `{ "mcpServers": { "bloodcast": { "command": "${BINARY}", "args": ["mcp"] } } }` },
];

export const RENDERS = [
  { output: "1080p H.265", seconds: 3.4, times: 4.7 },
  { output: "1080p H.264", seconds: 4.7, times: 3.4 },
  { output: "4K H.265", seconds: 11.4, times: 1.4 },
];
