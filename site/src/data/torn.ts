/** Repeatable jitter in -1..1, the one of src/ui/ink.blood. */
function rough(seed: number) {
  const h = Number((((BigInt(seed) * 2654435761n + 40503n) % 1000003n) * 7919n) % 2000n);
  return h / 1000 - 1;
}

/** A block of ink pressed onto the page, as `press` draws it in the app: straight sides, torn top and bottom. */
export function torn(seed: number, bites = 22, tear = 1.5) {
  const top: string[] = [];
  const foot: string[] = [];
  for (let i = 0; i < bites; i++) {
    const [from, to] = [(i / bites) * 100, ((i + 1) / bites) * 100].map((x) => `${x.toFixed(2)}%`);
    const bite = rough(seed + i * 3);
    const low = rough(seed + i * 5 + 1);
    const y = (tear * (bite > 0.55 ? 1.6 : bite < -0.7 ? 0 : 0.8)).toFixed(1);
    const z = (tear * (low > 0.6 ? 1.8 : low < -0.6 ? 0 : 0.9)).toFixed(1);
    top.push(`${from} ${y}px`, `${to} ${y}px`);
    foot.unshift(`${to} calc(100% - ${z}px)`, `${from} calc(100% - ${z}px)`);
  }
  return `polygon(${[...top, ...foot].join(",")})`;
}
