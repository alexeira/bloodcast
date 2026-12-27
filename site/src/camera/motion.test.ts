import { expect, test } from "bun:test";
import { autoZooms, bake, poseAt, type Sample } from "./motion.ts";

const walk = (duration: number): Sample[] =>
  Array.from({ length: duration * 60 + 1 }, (_, i) => ({ t: i / 60, x: 0.1 + (0.8 * i) / (duration * 60), y: 0.7 }));

test("a burst of clicks is one zoom, and clicks far apart are two", () => {
  const at = (t: number) => ({ t, x: 0.5, y: 0.5 });
  expect(autoZooms([at(2), at(2.4), at(3.1)], 10, 2).length).toBe(1);
  expect(autoZooms([at(1), at(7)], 10, 2).length).toBe(2);
  expect(autoZooms([at(9.9)], 10, 2).length).toBe(0);
});

test("the view holds the click it zooms on, and never leaves the canvas", () => {
  const samples = walk(8);
  const clicks = [{ t: 3, x: 0.4, y: 0.7 }, { t: 6.2, x: 0.72, y: 0.7 }];
  const poses = bake(8, samples, clicks, autoZooms(clicks, 8, 2));
  for (const p of poses) {
    for (const focus of [p.focusX, p.focusY]) {
      expect(focus).toBeGreaterThanOrEqual(0);
      expect(focus).toBeLessThanOrEqual(1);
    }
    expect(p.zoom).toBeGreaterThanOrEqual(1);
    expect(p.zoom).toBeLessThanOrEqual(2.0001);
  }
  for (const c of clicks) {
    const p = poseAt(poses, c.t);
    const seen = (c.x - (p.focusX - p.focusX / p.zoom)) * p.zoom;
    expect(p.zoom).toBeGreaterThan(1.8);
    expect(seen).toBeGreaterThan(0.1);
    expect(seen).toBeLessThan(0.9);
    expect(p.x).toBeCloseTo(c.x, 3);
  }
});

test("a take without a pointer stands still", () => {
  const p = poseAt(bake(1, [], [], []), 5);
  expect([p.zoom, p.x, p.y, p.press]).toEqual([1, 0.5, 0.5, 1]);
});
