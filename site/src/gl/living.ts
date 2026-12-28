import { canPress } from "./press.ts";

export const calm = matchMedia("(prefers-reduced-motion: reduce)");

interface Living {
  canvas: HTMLCanvasElement;
  most: number;
  scale: number;
  seen: boolean;
  stale: boolean;
  /** `false` when it could not draw yet, and has to be asked again. */
  draw: (canvas: HTMLCanvasElement, scale: number, seconds: number) => boolean | void;
}

const all = new Map<Element, Living>();
let running = 0;

function frame(now: number) {
  running = 0;
  for (const it of all.values()) {
    if (!it.seen || (calm.matches && !it.stale)) continue;
    it.stale = it.draw(it.canvas, it.scale, calm.matches ? 2 : now / 1000) === false && canPress();
  }
  wake();
}

function wake() {
  if (running || document.hidden) return;
  for (const it of all.values()) {
    if (it.seen && (!calm.matches || it.stale)) {
      running = requestAnimationFrame(frame);
      return;
    }
  }
}

const sight = new IntersectionObserver((entries) => {
  for (const entry of entries) {
    const it = all.get(entry.target);
    if (it) it.seen = entry.isIntersecting;
  }
  wake();
}, { rootMargin: "80px" });

const sizes = new ResizeObserver((entries) => {
  for (const entry of entries) {
    const it = all.get(entry.target);
    if (it) fit(it, entry.contentRect.width, entry.contentRect.height);
  }
  wake();
});

function fit(it: Living, width: number, height: number) {
  it.scale = Math.min(devicePixelRatio, it.most);
  it.canvas.width = Math.round(width * it.scale);
  it.canvas.height = Math.round(height * it.scale);
  it.stale = true;
}

document.addEventListener("visibilitychange", wake);
calm.addEventListener("change", () => {
  for (const it of all.values()) it.stale = true;
  wake();
});

/**
 * Draws a canvas on every frame that somebody can see. With reduced motion it is drawn once, and
 * again only when `refresh` says that something changed.
 */
export function living(canvas: HTMLCanvasElement, most: number, draw: Living["draw"]) {
  const it: Living = { canvas, most, scale: 1, seen: false, stale: true, draw };
  all.set(canvas, it);
  sight.observe(canvas);
  sizes.observe(canvas);
  return {
    refresh() {
      it.stale = true;
      wake();
    },
  };
}
