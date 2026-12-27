import changelog from "../../../CHANGELOG.md?raw";

export const SITE = "https://bloodcast.alexeira.com";
export const REPO = "https://github.com/alexeira/bloodcast";
export const LATEST = `${REPO}/releases/latest/download`;
export const VERSION = changelog.match(/^## (\S+)/m)![1];

export const INSTALL = "curl -fsSL https://raw.githubusercontent.com/alexeira/bloodcast/main/install.sh | sh";
export const DMG = `${LATEST}/Bloodcast.dmg`;
export const WINDOWS_ZIP = `${LATEST}/Bloodcast-windows.zip`;

export const TITLE = "Bloodcast: free screen recorder with automatic zoom";
export const DESCRIPTION =
  "Free, open source screen recorder for Mac and Windows. Every burst of clicks becomes a smooth zoom that follows your pointer. No account, no telemetry.";

export const WHAT =
  "Bloodcast is a free, open source screen recorder for macOS and Windows that moves the camera for you. It records a screen, a window or an area, turns every burst of clicks into a zoom that follows your pointer, and renders the finished video on your own computer.";

const BINARY = "/Applications/Bloodcast.app/Contents/MacOS/Bloodcast";
export const CONNECT = [
  { name: "Claude Code", code: `claude mcp add --scope user bloodcast -- ${BINARY} mcp` },
  { name: "Codex", code: `codex mcp add bloodcast -- ${BINARY} mcp` },
  { name: "Gemini", code: `gemini mcp add --scope user bloodcast ${BINARY} mcp` },
  { name: "OpenCode", code: `opencode mcp add --global bloodcast -- ${BINARY} mcp` },
  { name: "Cursor and others", code: `{ "mcpServers": { "bloodcast": { "command": "${BINARY}", "args": ["mcp"] } } }` },
];

export const RENDERS = [
  { output: "1080p H.265", seconds: "3.4 s", times: 4.7 },
  { output: "1080p H.264", seconds: "4.7 s", times: 3.4 },
  { output: "4K H.265", seconds: "11.4 s", times: 1.4 },
];

export const QUESTIONS = [
  {
    q: "Is Bloodcast free?",
    a: "Yes. Bloodcast is open source under the MIT licence, there is nothing to buy and you do not need an account.",
  },
  {
    q: "What does it run on?",
    a: "Macs with Apple Silicon and macOS 15 or later, and PCs with 64-bit Windows 11. The Windows version is the newer one and has been tried the least. There is no version for Intel Macs or Linux.",
  },
  {
    q: "How does the automatic zoom work?",
    a: "Bloodcast keeps where your pointer was and when you clicked. After you stop, it opens a zoom just before each burst of clicks, follows the pointer while you work and closes it once the pointer is quiet. You can move, stretch, aim by hand or remove every zoom, because the recording itself is never changed.",
  },
  {
    q: "Do my recordings leave my computer?",
    a: "No. Recording, captions and rendering all happen on your computer, and there is no telemetry. Bloodcast connects to look for a newer version once a day, which you can turn off, and to download a speech model when you ask for one. If you let an AI agent edit, what it reads or sees of a recording goes to whoever runs its model.",
  },
  {
    q: "Can it write captions?",
    a: "Yes, from your voice, with the word being said in colour. The speech model runs on your computer. You can correct the words, change how they look and save them as an .srt file.",
  },
  {
    q: "Can Claude, Codex or Cursor edit my recordings?",
    a: "Yes. Bloodcast has an MCP server with tools to cut, zoom, add text, write captions, look at frames and render. An agent cannot record your screen unless you start the server with --allow-recording.",
  },
  {
    q: "What does it export?",
    a: "MP4 in H.265 or H.264, at 720p, 1080p, 1440p or 4K, and 30, 60 or 120 frames a second. The video can be wide, square, vertical or the shape of the recording.",
  },
  {
    q: "Is it ready for real work?",
    a: "It is an early alpha that has been tried on a couple of Macs and one Windows PC. Keep the original of anything you cannot record twice.",
  },
];
