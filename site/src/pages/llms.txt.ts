import { DEB, DMG, INSTALL, INSTALL_WINDOWS, RENDERS, REPO, SITE, VERSION, WINDOWS_ZIP } from "../data/app.ts";
import { en } from "../words/en.ts";

const text = `# Bloodcast

> ${en.what.answer}

- Version: ${VERSION}, an early alpha
- Price: free, MIT licence, no account and no telemetry
- Systems: ${en.graph.systems}. Not for Intel Macs, X11 or Linux on ARM

## What it does

${en.graph.features.map((line) => `- ${line}`).join("\n")}

## Install

- Mac: \`${INSTALL}\`
- Mac, disk image: ${DMG}
- Windows, in PowerShell: \`${INSTALL_WINDOWS}\`
- Windows, zip: ${WINDOWS_ZIP}
- Linux: \`${INSTALL}\`
- Linux, package for Debian 12, Ubuntu 24.04 and later: ${DEB}

## Render speed

A 16 second window recording at 60 fps, on an M3 with 16 GB:

${RENDERS.map((r) => `- ${r.output}: ${r.seconds} s, ${r.times}x real time`).join("\n")}

## Questions

${en.questions.list.map(({ q, a }) => `### ${q}\n\n${a}`).join("\n\n")}

## More

- [Guide for agents](${SITE}/agents.md): how to connect over MCP, HTTP or the terminal, recipes and every tool
- [Changelog](${SITE}/changelog/): what changed in each version
- [En español](${SITE}/es/): this page in Spanish
- [Source](${REPO}): the code and the issues
`;
export const GET = () => new Response(text);
