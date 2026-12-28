import guide from "../../../docs/agents.md?raw";
export const GET = () => new Response(guide, { headers: { "Content-Type": "text/markdown; charset=utf-8" } });
