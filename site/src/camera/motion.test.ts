import assert from "node:assert/strict";
import { test } from "node:test";
import { autoZooms, bake, poseAt, type Sample } from "./motion.ts";

const walk = (duration: number): Sample[] =>
  Array.from({ length: duration * 60 + 1 }, (_, i) => ({ t: i / 60, x: 0.1 + (0.8 * i) / (duration * 60), y: 0.7 }));

test("a burst of clicks is one zoom, and clicks far apart are two", () => {
  const at = (t: number) => ({ t, x: 0.5, y: 0.5 });
  assert.equal(autoZooms([at(2), at(2.4), at(3.1)], 10, 2).length, 1);
  assert.equal(autoZooms([at(1), at(7)], 10, 2).length, 2);
  assert.equal(autoZooms([at(9.9)], 10, 2).length, 0);
});

test("the view holds the click it zooms on, and never leaves the canvas", () => {
  const samples = walk(8);
  const clicks = [{ t: 3, x: 0.4, y: 0.7 }, { t: 6.2, x: 0.72, y: 0.7 }];
  const poses = bake(8, samples, clicks, autoZooms(clicks, 8, 2));
  for (const p of poses) {
    assert.ok(p.focusX >= 0 && p.focusX <= 1 && p.focusY >= 0 && p.focusY <= 1 && p.zoom >= 1 && p.zoom <= 2.0001);
  }
  for (const c of clicks) {
    const p = poseAt(poses, c.t);
    const seen = (c.x - (p.focusX - p.focusX / p.zoom)) * p.zoom;
    assert.ok(p.zoom > 1.8, `zoomed in by the click, was ${p.zoom}`);
    assert.ok(seen > 0.1 && seen < 0.9, `the click is in view, at ${seen}`);
    assert.ok(Math.abs(p.x - c.x) < 0.001, "the pointer is on the click");
  }
});

test("a take without a pointer stands still", () => {
  const p = poseAt(bake(1, [], [], []), 5);
  assert.deepEqual([p.zoom, p.x, p.y, p.press], [1, 0.5, 0.5, 1]);
});
