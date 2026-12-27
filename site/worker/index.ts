interface Env { ASSETS: { fetch(request: Request): Promise<Response> } }

/** The bytes a `Range` header asks for, first and last, or nothing if it is not one this can serve. */
export function asked(range: string, size: number): [number, number] | undefined {
  const [, from, to] = /^bytes=(\d*)-(\d*)$/.exec(range) ?? [];
  if (!from && !to) return;
  const first = from ? Number(from) : Math.max(size - Number(to), 0);
  const last = from && to ? Math.min(Number(to), size - 1) : size - 1;
  return first <= last ? [first, last] : undefined;
}

/** Films only. Static assets answer a request for a part with the whole file, and Safari does not play a film served so. */
export default {
  async fetch(request: Request, env: Env) {
    const whole = await env.ASSETS.fetch(new Request(request.url, { method: "GET" }));
    if (!whole.ok) return whole;
    const headers = new Headers(whole.headers);
    headers.set("Accept-Ranges", "bytes");
    const body = await whole.arrayBuffer();
    const size = body.byteLength;
    const empty = request.method === "HEAD";
    const range = request.headers.get("Range");
    if (!range) {
      headers.set("Content-Length", String(size));
      return new Response(empty ? null : body, { headers });
    }
    const part = asked(range, size);
    if (!part) return new Response(null, { status: 416, headers: { "Content-Range": `bytes */${size}` } });
    const [first, last] = part;
    headers.set("Content-Range", `bytes ${first}-${last}/${size}`);
    headers.set("Content-Length", String(last - first + 1));
    return new Response(empty ? null : body.slice(first, last + 1), { status: 206, headers });
  },
};
