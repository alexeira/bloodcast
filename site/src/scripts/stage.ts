import { autoZooms, bake, poseAt, type Pose, type Sample, type Zoom } from "../camera/motion.ts";
import { calm, living } from "../gl/living.ts";
import { press } from "../gl/press.ts";
import { liveWords, number } from "../words/live.ts";
import { INK, LASTS, REACH, setPageSplash } from "./splash.ts";

const MOST = 12;
const PADDING = 0.075;
const PAUSE = "M8 6v12M16 6v12";
const PLAY = "M8.5 5.5l10 6.5-10 6.5z";

interface Act { t: number; what: string }
/** What was filmed. Places are fractions of the window, so a take survives another shape or size. */
interface Take { long: number; samples: Sample[]; clicks: Sample[]; acts: Act[] }
type Mode = "demo" | "rec" | "take";

const clock = (t: number) => `${Math.floor(t / 60)}:${(t % 60).toFixed(1).padStart(4, "0")}`;
const lang = document.documentElement.lang;
const live = liveWords(lang);

export function stage(root: HTMLElement) {
  const get = <T extends Element = HTMLElement>(name: string) => root.querySelector<T>(`[data-${name}]`)!;
  const scene = get("scene");
  const camera = get("camera");
  const card = get("card");
  const mock = get("window");
  const pointer = get<SVGElement>("pointer");
  const head = get<HTMLInputElement>("head");
  const says = get("says");
  const word = get("record-word");
  const icon = get("play-icon");
  const playButton = get("play");
  const buttons = [...mock.querySelectorAll<HTMLButtonElement>("[data-act]")];

  let mode: Mode = "demo";
  let take: Take = { long: 1, samples: [], clicks: [], acts: [] };
  let zooms: Zoom[] = [];
  let poses: Pose[] = [];
  let onScene: Sample[] = [];
  let now = 0;
  let playing = !calm.matches;
  let recordedFrom = 0;
  let backdrop = 1;
  let splash = 4;
  let amount = 1.8;
  let width = 0;
  let height = 0;
  let frame = { x: 0, y: 0, w: 1, h: 1 };
  let near = 0;
  const lean = [0, 0];

  function layOut() {
    width = scene.clientWidth;
    height = scene.clientHeight;
    const [w, h] = [mock.offsetWidth, mock.offsetHeight];
    const pad = Math.min(width, height) * PADDING;
    const k = Math.min((width - 2 * pad) / w, (height - 2 * pad) / h);
    frame = { x: (width - w * k) / 2 / width, y: (height - h * k) / 2 / height, w: (w * k) / width, h: (h * k) / height };
    Object.assign(card.style, {
      left: `${frame.x * width}px`, top: `${frame.y * height}px`, width: `${w * k}px`, height: `${h * k}px`,
      borderRadius: `${Math.min(width, height) * 0.018}px`,
    });
    mock.style.transform = `scale(${k})`;
    pointer.style.width = `${Math.max(16, width * 0.027)}px`;
  }

  const toScene = (s: Sample): Sample => ({ t: s.t, x: frame.x + s.x * frame.w, y: frame.y + s.y * frame.h });

  function rebake() {
    onScene = take.clicks.map(toScene);
    zooms = autoZooms(take.clicks, take.long, amount);
    poses = bake(take.long, take.samples.map(toScene), onScene, zooms);
  }

  /** The window as it was at `t`: every act up to then, over a clean one. */
  function show(t: number) {
    let page = 0;
    let loud = false;
    let shipped = false;
    let down = false;
    const tasks = new Set<number>();
    for (const act of take.acts) {
      if (act.t > t) break;
      const [kind, which] = act.what.split(":");
      if (kind === "page") page = Number(which);
      else if (kind === "loud") loud = !loud;
      else if (kind === "ship") {
        shipped = !shipped;
        down = t - act.t < 0.12;
      } else if (!tasks.delete(Number(which))) tasks.add(Number(which));
    }
    for (const button of buttons) {
      const [kind, which] = button.dataset.act!.split(":");
      if (kind === "ship") {
        button.textContent = shipped ? live.shipped : live.ship;
        button.toggleAttribute("data-down", down);
        continue;
      }
      const on = kind === "page" ? page === Number(which) : kind === "loud" ? loud : tasks.has(Number(which));
      if (button.ariaPressed !== String(on)) button.ariaPressed = String(on);
    }
    mock.toggleAttribute("data-loud", loud);
    const name = buttons[page].textContent!;
    const heading = get("heading");
    if (heading.textContent !== name) heading.textContent = name;
  }

  const FAR = 0.055;
  const stains = Array.from({ length: 3 }, () => {
    const canvas = document.createElement("canvas");
    canvas.hidden = true;
    get("splashes").append(canvas);
    return canvas;
  });
  function stain(zoom: number) {
    const far = Math.max(FAR * Math.min(width, height * 1.6), 20);
    const side = far * REACH * 2;
    // Drawn as large as the camera shows it, so it is sharp with the zoom in.
    const scale = Math.min(devicePixelRatio * zoom, 3);
    let used = 0;
    if (splash >= 0 && mode !== "rec") {
      for (const c of onScene) {
        const since = now - c.t;
        if (since <= 0 || since >= LASTS[splash] || used === stains.length) continue;
        const canvas = stains[used++];
        const pixels = Math.round(side * scale);
        if (canvas.width !== pixels) canvas.width = canvas.height = pixels;
        canvas.hidden = false;
        Object.assign(canvas.style, { width: `${side}px`, height: `${side}px`, transform: `translate(${c.x * width - side / 2}px, ${c.y * height - side / 2}px)` });
        press(canvas, "splash", { u_time: since, u_kind: splash, u_far: far, u_ink: INK }, pixels / side);
      }
    }
    for (; used < stains.length; used++) stains[used].hidden = true;
  }

  function paint() {
    if (mode === "rec") {
      camera.style.transform = "";
      stain(1);
    } else {
      const p = poseAt(poses, now);
      camera.style.transform = `translate(${-p.focusX * (p.zoom - 1) * width}px, ${-p.focusY * (p.zoom - 1) * height}px) scale(${p.zoom})`;
      pointer.style.transform = `translate(${p.x * width}px, ${p.y * height}px) scale(${p.press})`;
      show(now);
      stain(p.zoom);
    }
    get("now").textContent = clock(now);
    const share = String(now / (mode === "rec" ? MOST : take.long));
    if (document.activeElement !== head || playing) head.value = share;
    head.setAttribute("aria-valuetext", clock(now));
  }

  function setPlaying(next: boolean) {
    playing = next;
    icon.setAttribute("d", next ? PAUSE : PLAY);
    playButton.ariaLabel = next ? live.pause : live.play;
    artery.refresh();
  }
  function setMode(next: Mode) {
    mode = next;
    root.dataset.mode = next;
    mock.inert = next !== "rec";
    word.textContent = next === "rec" ? live.stop : next === "take" ? live.again : live.record;
    get("long").textContent = clock(next === "rec" ? MOST : take.long);
  }

  const place = (x: number, y: number) => {
    const box = card.getBoundingClientRect();
    return { x: (x - box.left) / box.width, y: (y - box.top) / box.height };
  };
  const recorded = () => (performance.now() - recordedFrom) / 1000;

  function record() {
    take = { long: MOST, samples: [], clicks: [], acts: [] };
    zooms = [];
    show(0);
    now = 0;
    recordedFrom = performance.now();
    setMode("rec");
    setPlaying(true);
    says.textContent = live.recording;
    if (matchMedia("(max-width: 61.99rem)").matches) scene.scrollIntoView({ block: "nearest" });
  }
  function stop() {
    take.long = Math.max(recorded(), 1);
    if (take.long > MOST) take.long = MOST;
    setMode("take");
    layOut();
    rebake();
    now = 0;
    setPlaying(true);
    const clicks = take.clicks.length;
    says.textContent = clicks
      ? live.made(clicks, zooms.length)
      : live.none;
    paint();
  }

  scene.addEventListener("pointermove", (event) => {
    if (mode !== "rec") return;
    take.samples.push({ t: recorded(), ...place(event.clientX, event.clientY) });
  });
  scene.addEventListener("click", (event) => {
    if (mode !== "rec") {
      says.textContent = live.first;
      return;
    }
    const button = (event.target as Element).closest<HTMLButtonElement>("[data-act]");
    let at = place(event.clientX, event.clientY);
    if (event.detail === 0 && button) {
      const box = button.getBoundingClientRect();
      at = place(box.left + box.width / 2, box.top + box.height / 2);
    }
    const t = recorded();
    take.samples.push({ t, ...at });
    take.clicks.push({ t, ...at });
    if (button) take.acts.push({ t, what: button.dataset.act! });
    show(t);
  });
  get("record").addEventListener("click", () => (mode === "rec" ? stop() : record()));
  playButton.addEventListener("click", () => {
    if (!playing && now >= take.long) now = 0;
    setPlaying(!playing);
  });
  head.addEventListener("input", () => {
    setPlaying(false);
    now = Number(head.value) * take.long;
    paint();
    artery.refresh();
  });

  function setShape(input: HTMLInputElement) {
    const [w, h] = input.value.split(":").map(Number);
    scene.style.setProperty("--ratio", String(w / h));
  }
  if (matchMedia("(max-width: 47.99rem)").matches) {
    // A wide video on a phone leaves the window too small for a finger.
    const square = root.querySelector<HTMLInputElement>("[value='1:1']")!;
    square.checked = true;
    setShape(square);
  }

  root.addEventListener("change", (event) => {
    const input = event.target as HTMLInputElement;
    if (input.name === "backdrop") {
      backdrop = Number(input.value);
      ground.refresh();
      stillGround = "";
    } else if (input.name === "splash") {
      splash = Number(input.value);
      setPageSplash(splash);
    } else if (input.name === "shape") {
      setShape(input);
    }
  });
  const dial = root.querySelector<HTMLInputElement>("[name=amount]")!;
  dial.addEventListener("input", () => {
    amount = Number(dial.value);
    dial.style.setProperty("--share", `${((amount - 1.2) / 2.8) * 100}%`);
    get("amount-shown").textContent = `${number(amount, lang, 1)}×`;
    if (mode === "rec") return;
    rebake();
    paint();
  });

  /** A hand that goes from place to place, easing in and out, and clicks where it stops. */
  function rehearse(): Take {
    const box = mock.getBoundingClientRect();
    const middle = (what: string, dx = 0) => {
      const b = mock.querySelector(`[data-act="${what}"]`)!.getBoundingClientRect();
      return { x: (b.left + b.width * (0.5 + dx) - box.left) / box.width, y: (b.top + b.height / 2 - box.top) / box.height };
    };
    const steps: [number, number, { x: number; y: number }, string?][] = [
      [0.9, 1.7, middle("task:0", -0.36), "task:0"],
      [2.1, 2.7, middle("task:1", -0.34), "task:1"],
      [5.4, 6.6, middle("loud:0"), "loud:0"],
      [7.2, 8.0, middle("ship:0"), "ship:0"],
      [10.0, 11.2, { x: 0.62, y: 0.3 }],
    ];
    const samples: Sample[] = [];
    const clicks: Sample[] = [];
    const acts: Act[] = [];
    let at = { x: 0.8, y: 0.16 };
    let step = 0;
    for (let t = 0; t <= 12; t += 1 / 60) {
      while (step < steps.length && t > steps[step][1]) at = steps[step++][2];
      const [from, to, goal] = steps[step] ?? [99, 100, at];
      const u = Math.min(Math.max((t - from) / (to - from), 0), 1);
      const k = u * u * u * (u * (u * 6 - 15) + 10);
      samples.push({ t, x: at.x + (goal.x - at.x) * k, y: at.y + (goal.y - at.y) * k - 0.05 * Math.sin(Math.PI * k) });
    }
    for (const [, to, goal, what] of steps) {
      if (!what) continue;
      clicks.push({ t: to + 0.08, ...goal });
      acts.push({ t: to + 0.08, what });
    }
    return { long: 12, samples, clicks, acts };
  }

  let stillGround = "";
  const ground = living(get<HTMLCanvasElement>("ground"), 2, (canvas, scale) => {
    // The backdrop stands still, as in the app, so it is painted when it changes and not on each frame.
    const wanted = `${backdrop} ${canvas.width} ${canvas.height}`;
    if (wanted === stillGround) return;
    const drawn = press(canvas, "backdrop", { u_kind: backdrop }, scale);
    if (drawn) stillGround = wanted;
    return drawn;
  });
  for (const canvas of root.querySelectorAll<HTMLCanvasElement>("[data-tile]")) {
    let still = "";
    living(canvas, 2, (canvas, scale) => {
      if (still === `${canvas.width}`) return;
      const drawn = press(canvas, "backdrop", { u_kind: Number(canvas.dataset.tile) }, scale);
      if (drawn) still = `${canvas.width}`;
      return drawn;
    });
  }

  let before = 0;
  let flow = 0;
  const zoomList = new Float32Array(32);
  const clickList = new Float32Array(24);
  const artery = living(get<HTMLCanvasElement>("artery"), 2, (canvas, scale, seconds) => {
    if (mode === "rec") now = Math.min(recorded(), MOST);
    zoomList.fill(0);
    zooms.slice(0, 8).forEach((z, i) => zoomList.set([z.start, z.end, z.scale, 1], i * 4));
    clickList.fill(-1);
    clickList.set(take.clicks.slice(0, 24).map((c) => c.t));
    if (playing) flow += Math.min(Math.max(seconds - before, 0), 0.1);
    before = seconds;
    return press(canvas, "artery", {
      u_time: seconds, u_duration: take.long, u_from: 0, u_to: mode === "rec" ? Math.max(now, 0.01) : take.long, u_head: now,
      u_beat: playing ? Math.abs(Math.sin(seconds * 3.1)) ** 6 : 0, u_flow: flow, u_margin: 10, u_pin: 1,
      u_zooms: zoomList, u_clicks: clickList, u_gone: [-2, -1],
    }, scale);
  });

  const drop = get<HTMLCanvasElement>("drop");
  let hovered = false;
  const recordButton = get("record");
  recordButton.addEventListener("pointerenter", (event) => (hovered = (event as PointerEvent).pointerType === "mouse"));
  recordButton.addEventListener("pointerleave", () => (hovered = false));
  recordButton.addEventListener("pointermove", (event) => {
    const box = drop.getBoundingClientRect();
    const e = event as PointerEvent;
    lean[0] = Math.max(-0.5, Math.min(0.5, (e.clientX - box.left - box.width / 2) / box.width));
    lean[1] = Math.max(-0.5, Math.min(0.5, (e.clientY - box.top - box.height / 2) / box.height));
  });
  living(drop, 2, (canvas, scale, seconds) => {
    near += ((hovered || mode === "rec" ? 1 : 0) - near) * 0.12;
    return press(canvas, "drop", { u_time: seconds, u_lean: [lean[0] * near, lean[1] * near], u_near: near }, scale);
  });

  let seen = false;
  let tick = 0;
  let last = 0;
  const run = (at: number) => {
    tick = seen && !document.hidden ? requestAnimationFrame(run) : 0;
    // A frame can carry a time from before the one that woke it.
    const dt = Math.min(Math.max(at - last, 0) / 1000, 0.1);
    last = at;
    if (mode === "rec") {
      now = recorded();
      if (now >= MOST) return stop();
      if (calm.matches) artery.refresh();
    } else if (playing) {
      now += dt;
      if (now >= take.long) {
        if (calm.matches) {
          now = take.long;
          setPlaying(false);
        } else now = 0;
      }
      if (calm.matches) artery.refresh();
    } else return;
    paint();
  };
  const wake = () => {
    if (!tick) {
      last = performance.now();
      tick = requestAnimationFrame(run);
    }
  };
  new IntersectionObserver(([entry]) => {
    seen = entry.isIntersecting;
    if (seen) wake();
  }).observe(root);
  document.addEventListener("visibilitychange", wake);

  let rehearsed = 0;
  new ResizeObserver(() => {
    if (mode === "rec") return layOut();
    layOut();
    // The window has another layout when it is narrow, and the hand must still find the buttons.
    if (mode === "demo" && rehearsed !== mock.offsetWidth) {
      rehearsed = mock.offsetWidth;
      take = rehearse();
      setMode("demo");
    }
    rebake();
    paint();
  }).observe(scene);
  setPlaying(playing);
}
