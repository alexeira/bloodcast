import { expect, test } from "bun:test";

const versions = async (path: string) =>
  (await Bun.file(new URL(path, import.meta.url)).text()).split(/^## /m).slice(1).map((part) => `${part.split("\n")[0]}: ${part.match(/^- /gm)?.length}`);

test("the changelog in Spanish has every version of the app's, with as many changes", async () => {
  expect(await versions("./changelog.es.md")).toEqual(await versions("../../../CHANGELOG.md"));
});
