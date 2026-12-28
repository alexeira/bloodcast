import { expect, test } from "bun:test";
import film, { asked } from "./index.ts";

const bytes = Uint8Array.from({ length: 100 }, (_, i) => i);
const env = { ASSETS: { fetch: async () => new Response(bytes, { headers: { "Content-Type": "video/mp4" } }) } };
const get = (range?: string) => film.fetch(new Request("https://x.dev/a.mp4", { headers: range ? { Range: range } : {} }), env);

test("a film is served in the parts a player asks for", async () => {
  const probe = await get("bytes=0-1");
  expect([probe.status, probe.headers.get("Content-Range"), probe.headers.get("Content-Type")]).toEqual([206, "bytes 0-1/100", "video/mp4"]);
  expect([...new Uint8Array(await probe.arrayBuffer())]).toEqual([0, 1]);
  expect((await get("bytes=90-")).headers.get("Content-Range")).toBe("bytes 90-99/100");
  expect((await get("bytes=-10")).headers.get("Content-Range")).toBe("bytes 90-99/100");
  expect((await get("bytes=50-900")).headers.get("Content-Range")).toBe("bytes 50-99/100");
});

test("without a range it is whole, and past the end it is refused", async () => {
  const whole = await get();
  expect([whole.status, whole.headers.get("Accept-Ranges"), (await whole.arrayBuffer()).byteLength]).toEqual([200, "bytes", 100]);
  expect((await get("bytes=100-")).status).toBe(416);
  expect(asked("lines=0-1", 100)).toBeUndefined();
});
