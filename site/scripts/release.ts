import { $ } from "bun";

/** Publishes what is committed, under the name of its commit, so that `bun run releases` says what each one was. */
const changed = await $`git status --porcelain -- . ../docs/agents.md ../CHANGELOG.md ../assets/mark.png`.text();
if (changed.trim()) {
  console.error(`Commit these first, or the release could not be told from its commit:\n${changed}`);
  process.exit(1);
}
const commit = (await $`git log -1 --format=${"%h %s"}`.text()).trim().slice(0, 100);
await $`bun run check`;
await $`bun run build`;
await $`bunx wrangler deploy --message ${commit}`;
