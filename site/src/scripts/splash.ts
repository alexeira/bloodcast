import { canPress, prepare, press } from "../gl/press.ts";

/** Seconds each one lasts and how far it reaches, as `kindDur` and `reachOf` say in the shader. */
export const LASTS = [0.95, 1.1, 0.72, 0.66, 1.05];
export const REACH = 1.55;
export const INK = [0.8627, 0.1216, 0.2275];

const FAR = 44;
const SIDE = FAR * REACH * 2;
let kind = 4;

/** The page splashes with the kind chosen in the stage. `-1` is none. */
export const setPageSplash = (next: number) => (kind = next);

function splashAt(x: number, y: number) {
  const scale = Math.min(devicePixelRatio, 2);
  const canvas = document.createElement("canvas");
  canvas.width = canvas.height = Math.round(SIDE * scale);
  canvas.className = "page-splash";
  canvas.ariaHidden = "true";
  canvas.style.transform = `translate(${x - SIDE / 2}px, ${y - SIDE / 2}px)`;
  document.body.append(canvas);
  const which = kind;
  const from = performance.now();
  const step = (now: number) => {
    const t = Math.max(now - from, 1) / 1000;
    if (t >= LASTS[which]) return canvas.remove();
    press(canvas, "splash", { u_time: t, u_kind: which, u_far: FAR, u_ink: INK }, scale);
    requestAnimationFrame(step);
  };
  requestAnimationFrame(step);
}

export function splashOnClicks() {
  setTimeout(() => prepare("splash"), 1500);
  window.addEventListener("click", (event) => {
    if (kind < 0 || event.detail === 0 || matchMedia("(prefers-reduced-motion: reduce)").matches || !canPress()) return;
    if ((event.target as Element).closest("[data-own-splash], input")) return;
    splashAt(event.clientX, event.clientY);
  });
}
