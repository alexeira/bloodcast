/** The camera of src/motion.blood. Positions are fractions of the canvas, times are seconds. */
export const BAKE_HZ = 120;

export interface Sample { t: number; x: number; y: number }
export interface Zoom { start: number; end: number; scale: number }
export interface Pose { focusX: number; focusY: number; zoom: number; x: number; y: number; press: number }

const ZOOM_RATE = 6;
const PAN_RATE = 6.5;
const CURSOR_RATE = 24;
/** How far from the middle of the view the pointer may stray before the camera goes after it, in views. */
const SLACK = 0.16;

const clamp = (x: number, lo: number, hi: number) => (x < lo ? lo : x > hi ? hi : x);
const mix = (a: number, b: number, k: number) => a + (b - a) * k;

/** A critically damped spring, advanced by its exact solution so the step size never changes the path. */
class Spring {
  x: number;
  v = 0;
  constructor(x: number) {
    this.x = x;
  }
  step(target: number, rate: number, dt: number) {
    const d = this.x - target;
    const decay = Math.exp(-rate * dt);
    const k = (this.v + rate * d) * dt;
    this.v = (this.v - rate * k) * decay;
    this.x = target + (d + k) * decay;
  }
}

function focusFor(center: number, zoom: number) {
  if (zoom <= 1.0001) return clamp(center, 0, 1);
  return clamp((center - 0.5 / zoom) / (1 - 1 / zoom), 0, 1);
}

function pointerReader(samples: Sample[]) {
  let hint = 0;
  return (t: number): [number, number] => {
    if (!samples.length) return [0.5, 0.5];
    while (hint + 1 < samples.length && samples[hint + 1].t <= t) hint++;
    while (hint > 0 && samples[hint].t > t) hint--;
    const a = samples[hint];
    const b = samples[hint + 1];
    if (!b || t <= a.t) return [a.x, a.y];
    const k = clamp((t - a.t) / (b.t - a.t), 0, 1);
    return [mix(a.x, b.x, k), mix(a.y, b.y, k)];
  };
}

function clickPin(away: number) {
  const k = clamp(1 - Math.abs(away) / 0.14, 0, 1);
  return k * k * (3 - 2 * k);
}

function pressDepth(since: number) {
  if (since < -0.07 || since > 0.26) return 1;
  const k = since < 0 ? 1 + since / 0.07 : 1 - since / 0.26;
  return 1 - 0.24 * k * k * (3 - 2 * k);
}

/** Zooms that open just before each burst of clicks and close once the pointer has been quiet. */
export function autoZooms(clicks: Sample[], duration: number, scale: number): Zoom[] {
  const out: Zoom[] = [];
  for (const c of clicks) {
    if (c.t < 0 || c.t > duration - 0.35) continue;
    const start = clamp(c.t - 0.65, 0, duration);
    const end = clamp(c.t + 1.5, 0, duration);
    const last = out.at(-1);
    if (last && start - last.end < 1.6) last.end = end;
    else out.push({ start, end, scale });
  }
  return out;
}

function follow(center: [number, number], x: number, y: number, scale: number): [number, number] {
  const far = Math.hypot(x - center[0], y - center[1]) * scale;
  if (far <= SLACK) return center;
  const k = 1 - SLACK / far;
  const edge = 0.5 / scale;
  return [clamp(mix(center[0], x, k), edge, 1 - edge), clamp(mix(center[1], y, k), edge, 1 - edge)];
}

/** Smooths a stretch forward and then backward, so it eases in and out of every move without falling behind. */
function soften(path: [number, number][], from: number, to: number) {
  if (to <= from) return;
  const pass = (first: number, step: number) => {
    const x = new Spring(path[first][0]);
    const y = new Spring(path[first][1]);
    for (let i = first; i >= from && i < to; i += step) {
      x.step(path[i][0], PAN_RATE, 1 / BAKE_HZ);
      y.step(path[i][1], PAN_RATE, 1 / BAKE_HZ);
      path[i] = [x.x, y.x];
    }
  };
  pass(from, 1);
  pass(to - 1, -1);
}

/** One pose every `1 / BAKE_HZ` seconds from `0` to the end of the take. */
export function bake(duration: number, samples: Sample[], clicks: Sample[], zooms: Zoom[]): Pose[] {
  const dt = 1 / BAKE_HZ;
  const count = Math.ceil(duration * BAKE_HZ) + 1;
  const out: Pose[] = [];
  const path: [number, number][] = [];
  // The cursor spring trails its target by two time constants, so it aims that far ahead.
  const ahead = 2 / CURSOR_RATE;
  const shown = pointerReader(samples);
  const looked = pointerReader(samples);
  const [x0, y0] = shown(ahead);
  const sx = new Spring(x0);
  const sy = new Spring(y0);
  const depth = new Spring(0);
  let center: [number, number] = [0.5, 0.5];
  let focus: [number, number] = [0.5, 0.5];
  let from = 0;
  let waits = -1;
  let open = -1;
  let next = 0;
  for (let i = 0; i < count; i++) {
    const t = i * dt;
    if (i > 0) {
      const [px, py] = shown(t + ahead);
      sx.step(px, CURSOR_RATE, dt);
      sy.step(py, CURSOR_RATE, dt);
    }
    while (next < clicks.length && clicks[next].t + 0.5 * dt < t) next++;
    const pose: Pose = { focusX: 0.5, focusY: 0.5, zoom: 1, x: sx.x, y: sy.x, press: 1 };
    for (const c of [clicks[next], clicks[next - 1]]) {
      if (!c) continue;
      const pin = clickPin(t - c.t);
      pose.x = mix(pose.x, c.x, pin);
      pose.y = mix(pose.y, c.y, pin);
      pose.press = Math.min(pose.press, pressDepth(t - c.t));
    }

    const now = zooms.findIndex((z) => t >= z.start && t < z.end);
    const target = now < 0 ? 1 : zooms[now].scale;
    if (now >= 0) {
      const [lx, ly] = looked(t);
      if (open < 0) {
        // Aim at the click that opened the zoom, not at where the pointer still is, and wait there for it.
        const coming = clicks[next];
        const soon = coming !== undefined && coming.t - t < 1;
        waits = soon ? coming.t : -1;
        const edge = 0.5 / target;
        center = [clamp(soon ? coming.x : lx, edge, 1 - edge), clamp(soon ? coming.y : ly, edge, 1 - edge)];
        if (depth.x < 0.02) {
          // Nothing of the last place shows any more, so the path starts anew instead of traveling.
          soften(path, from, i);
          from = i;
        }
      } else if (t >= waits) {
        center = follow(center, lx, ly, target);
      }
      focus = [focusFor(center[0], target), focusFor(center[1], target)];
    }
    path.push(focus);
    open = now;
    // Springing the logarithm makes zooming in and out feel equally fast.
    if (i > 0) depth.step(Math.log(target), ZOOM_RATE, dt);
    pose.zoom = Math.max(1, Math.exp(depth.x));
    out.push(pose);
  }
  soften(path, from, count);
  for (let i = 0; i < count; i++) {
    out[i].focusX = clamp(path[i][0], 0, 1);
    out[i].focusY = clamp(path[i][1], 0, 1);
  }
  return out;
}

export function poseAt(poses: Pose[], t: number): Pose {
  const at = clamp(t * BAKE_HZ, 0, poses.length - 1);
  const i = Math.floor(at);
  const a = poses[i];
  const b = poses[i + 1] ?? a;
  const k = at - i;
  return {
    focusX: mix(a.focusX, b.focusX, k),
    focusY: mix(a.focusY, b.focusY, k),
    zoom: mix(a.zoom, b.zoom, k),
    x: mix(a.x, b.x, k),
    y: mix(a.y, b.y, k),
    press: mix(a.press, b.press, k),
  };
}
