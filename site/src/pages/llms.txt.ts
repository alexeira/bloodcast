import { DMG, INSTALL, QUESTIONS, RENDERS, REPO, SITE, VERSION, WHAT, WINDOWS_ZIP } from "../data/app.ts";
import { app } from "../data/graph.ts";

const text = `# Bloodcast

> ${WHAT}

- Version: ${VERSION}, an early alpha
- Price: free, MIT licence, no account and no telemetry
- Systems: ${app.operatingSystem}. Not for Intel Macs or Linux

## What it does

${app.featureList.map((line) => `- ${line}`).join("\n")}

## Install

- Mac: \`${INSTALL}\`
- Mac, disk image: ${DMG}
- Windows: ${WINDOWS_ZIP}

## Render speed

A 16 second window recording at 60 fps, on an M3 with 16 GB:

${RENDERS.map((r) => `- ${r.output}: ${r.seconds}, ${r.times}x real time`).join("\n")}

## Questions

${QUESTIONS.map(({ q, a }) => `### ${q}\n\n${a}`).join("\n\n")}

## More

- [Guide for agents](${SITE}/agents.md): how to connect over MCP, HTTP or the terminal, recipes and every tool
- [Changelog](${SITE}/changelog/): what changed in each version
- [Source](${REPO}): the code and the issues
`;
export const GET = () => new Response(text);
