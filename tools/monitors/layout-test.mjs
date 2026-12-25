// Tests shell/services/monitors/monitors.js: neighbours never overlap after any monitor grows or shrinks in common layouts, the revert puts them back exactly, Native is the preferred mode and a lost EDID is told apart.
//
// Usage: node tools/monitors/layout-test.mjs (the flake check
// monitors-layout runs it). It loads monitors.js as QML would, a
// `.pragma library` file of plain functions (its `.import` lines are dropped).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

const path = fileURLToPath(new URL("../../shell/services/monitors/monitors.js", import.meta.url));
const source = readFileSync(path, "utf8")
  .replace(".pragma library", "")
  .replace(/^\.import .*$/gm, "");
const R = new Function(source + "\nreturn { neighbours, logical, resolutions, lost };")();

const mon = (name, x, y, width, height, extra = {}) =>
  Object.assign({ name, x, y, width, height, scale: 1, transform: 0 }, extra);

const layouts = {
  "2x2": [
    mon("A", 0, 0, 2560, 1440),
    mon("B", 2560, 0, 2560, 1440),
    mon("C", 0, 1440, 2560, 1440),
    mon("D", 2560, 1440, 2560, 1440),
  ],
  L: [mon("A", 0, 0, 2560, 1440), mon("C", 0, 1440, 2560, 1440), mon("D", 2560, 1440, 1920, 1080)],
  "portrait beside": [
    mon("A", 0, 0, 2560, 1440),
    mon("B", 2560, 0, 2560, 1440, { transform: 1 }),
    mon("C", 0, 1440, 2560, 1440),
  ],
  "vertical stack": [mon("A", 0, 0, 2560, 1440), mon("B", 0, 1440, 1920, 1080), mon("C", 0, 2520, 2560, 1440)],
  row: [mon("A", 0, 0, 2560, 1440), mon("B", 2560, 0, 1920, 1080), mon("C", 4480, 0, 1920, 1080)],
};
const sizes = [
  [3840, 2160],
  [1920, 1080],
  [1280, 720],
  [1280, 1440],
];

function box(m) {
  return Object.assign({ name: m.name, x: m.x, y: m.y }, R.logical(m));
}

function overlapping(all) {
  const boxes = all.map(box);
  for (let i = 0; i < boxes.length; i++)
    for (let j = i + 1; j < boxes.length; j++) {
      const a = boxes[i],
        b = boxes[j];
      if (a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h) return a.name + " and " + b.name;
    }
  return "";
}

// MonitorConfig.apply: the monitor and its moved neighbours change, and
// the revert writes back what each was before (captured first).
function apply(all, name, size) {
  const old = all.find((m) => m.name === name);
  const now = Object.assign({}, old, { width: size[0], height: size[1] });
  const moved = R.neighbours(all, old, now);
  const captured = [old].concat(moved.map((m) => all.find((a) => a.name === m.name)));
  const after = all.map((m) => (m.name === name ? now : (moved.find((n) => n.name === m.name) ?? m)));
  const reverted = after.map((m) => captured.find((c) => c.name === m.name) ?? m);
  return { after, reverted, moved };
}

let count = 0;
for (const [layout, all] of Object.entries(layouts)) {
  assert.equal(overlapping(all), "", layout + " starts overlapping");
  for (const m of all)
    for (const size of sizes) {
      const { after, reverted } = apply(all, m.name, size);
      const what = layout + ": " + m.name + " to " + size.join("x");
      assert.equal(overlapping(after), "", what + " overlaps");
      assert.deepEqual(reverted, all, what + " does not revert exactly");
      count++;
    }
}

// Closing gaps where nothing else is in the way.
{
  const row = layouts.row;
  const { after } = apply(row, "A", [1920, 1080]);
  assert.deepEqual(
    after.map((m) => m.x),
    [0, 1920, 3840],
    "a row closes up after a shrink",
  );
  const stack = layouts["vertical stack"];
  assert.deepEqual(
    apply(stack, "A", [3840, 2160]).after.map((m) => m.y),
    [0, 2160, 3240],
    "a stack moves down after a grow",
  );
}

// Native is the first mode's size, the list largest first.
{
  const tv = mon("TV", 0, 0, 3840, 2160, {
    make: "LG",
    model: "TV",
    availableModes: ["3840x2160@60.00Hz", "4096x2160@60.00Hz", "1920x1080@60.00Hz"],
  });
  const list = R.resolutions(tv);
  assert.deepEqual(
    list.map((r) => r.key),
    ["4096x2160", "3840x2160", "1920x1080"],
  );
  assert.deepEqual(
    list.filter((r) => r.native).map((r) => r.key),
    ["3840x2160"],
  );
}

// A lost EDID: the kernel's VESA modes and no make or model.
{
  const vesa = ["640x480@59.94Hz", "800x600@60.32Hz", "848x480@60.00Hz", "1024x768@60.00Hz"];
  assert.equal(R.lost(mon("DP-4", 0, 0, 640, 480, { make: "", model: "", availableModes: vesa })), "640x480");
  assert.equal(
    R.lost(mon("DP-4", 0, 0, 1024, 768, { make: "", model: "", availableModes: ["640x480@59.94Hz"] })),
    "1024x768",
  );
  assert.equal(
    R.lost(mon("PJ", 0, 0, 1024, 768, { make: "EPS", model: "Projector", availableModes: ["1024x768@60.00Hz"] })),
    "",
    "a projector with an EDID",
  );
  assert.equal(
    R.lost(mon("H", 0, 0, 1920, 1080, { make: "", model: "", availableModes: ["1920x1080@60.00Hz"] })),
    "",
    "a mode above 1024x768",
  );
  assert.equal(R.lost(mon("H", 0, 0, 1920, 1080, { make: "", model: "", availableModes: [] })), "", "no modes at all");
}

console.log("monitors.js: " + count + " layout changes, no overlap, exact reverts");
