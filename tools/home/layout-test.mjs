// The Home grid's placement (shell/panel/home/layout.js) and its saved layout (store.js).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const read = (file) =>
  readFileSync(new URL(`../../shell/panel/home/layout/${file}`, import.meta.url), "utf8").replace(
    /^\.(pragma|import).*$/gm,
    "",
  );
const load = (file, names, ...args) => new Function(...args, `${read(file)}\nreturn { ${names} };`);
const L = load("layout.js", "COLS, dim, hit, compact, rows, footprint, copy")();
Object.assign(L, load("ops.js", "place, move, add, remove, resize, nearest, cycle, neighbor", "Layout")(L));
const S = load("store.js", "parse, first, split, pack")();

const two = { sizes: ["S", "Wide", "Large"], wide: 2 };
const specs = { a: two, b: two, c: two, d: two, m: { sizes: ["S", "Wide", "Large"], wide: 4 } };
const at = (id, size, x, y) => ({ id, size, x, y });
const spots = (list) => Object.fromEntries(list.map((i) => [i.id, [i.x, i.y]]));

test("a colliding widget moves down and empty rows close", () => {
  const list = [at("a", "Wide", 0, 0), at("b", "Wide", 2, 0), at("c", "Wide", 0, 7)];
  assert.deepEqual(spots(L.compact(specs, list)), { a: [0, 0], b: [2, 0], c: [0, 1] });
  assert.deepEqual(spots(L.place(specs, list, "c", 0, 0)), { a: [0, 1], b: [2, 0], c: [0, 0] });
});

test("two of the same size swap", () => {
  const list = [at("a", "S", 0, 0), at("b", "S", 3, 0)];
  assert.deepEqual(spots(L.place(specs, list, "a", 3, 0)), { a: [3, 0], b: [0, 0] });
});

test("what was below stays below", () => {
  const list = [at("a", "S", 0, 0), at("b", "Large", 0, 1), at("c", "S", 0, 3)];
  const grown = L.resize(specs, list, "a", "Large");
  assert.deepEqual(spots(grown), { a: [0, 0], b: [0, 2], c: [0, 4] });
});

test("add takes the first free spot, remove closes the gap", () => {
  const list = [at("a", "Wide", 0, 0), at("m", "Wide", 0, 1)];
  const added = L.add(specs, list, "b", "Wide");
  assert.deepEqual(spots(added).b, [2, 0]);
  assert.deepEqual(spots(L.remove(specs, added, "a")), { m: [0, 1], b: [2, 0] });
  assert.equal(L.rows(specs, added), 2);
});

test("there is no limit on the count", () => {
  const all = {};
  let list = [];
  for (let i = 0; i < 40; i++) {
    all[`w${i}`] = two;
    list = L.add(all, list, `w${i}`, "S");
  }
  assert.equal(list.length, 40);
  assert.equal(L.rows(all, list), 10);
});

test("keyboard moves skip to the next cell that changes something", () => {
  const list = [at("a", "Wide", 0, 0), at("b", "Wide", 0, 1)];
  assert.deepEqual(spots(L.move(specs, list, "a", 0, 1)), { a: [0, 1], b: [0, 0] });
  assert.equal(L.move(specs, list, "a", -1, 0), null);
});

test("sizes: nearest to a footprint, and the next one", () => {
  assert.equal(L.nearest(two, 1, 1), "S");
  assert.equal(L.nearest(two, 3.8, 2.1), "Large");
  assert.equal(L.cycle(two, "Large"), "S");
});

test("the neighbour in a direction", () => {
  const list = [at("a", "S", 0, 0), at("b", "S", 1, 0), at("c", "S", 0, 1)];
  assert.equal(L.neighbor(specs, list, "a", 1, 0), "b");
  assert.equal(L.neighbor(specs, list, "a", 0, 1), "c");
  assert.equal(L.neighbor(specs, list, "a", -1, 0), "");
});

test("a corrupted value is no layout, a bad entry is skipped", () => {
  for (const raw of [null, undefined, 3, "x", {}, { widgets: "x" }]) assert.equal(S.parse(raw), null);
  const list = S.parse({
    version: 2,
    widgets: [null, { id: 3 }, at("a", "S", -4, 1e12), at("a", "S", 0, 0), at("z", "Huge", "2", null)],
  });
  assert.deepEqual(list, [at("a", "S", 0, 999), at("z", "Huge", 2, 0)]);
  assert.deepEqual(S.parse({ version: 2, widgets: [] }), []);
});

test("unknown widgets are kept in the file and skipped on screen", () => {
  const list = [at("a", "S", 0, 0), at("gone/plugin", "S", 1, 0), at("b", "Huge", 2, 0)];
  const { shown, kept } = S.split(list, (w) => w.id === "a");
  assert.equal(shown.length, 1);
  assert.deepEqual(S.pack(shown, kept), { version: 2, widgets: [list[1], list[2], list[0]] });
  assert.equal(S.pack([at("b", "S", 0, 0)], kept).widgets.length, 2);
});

test("hidden glances stay out of the first layout", () => {
  const ids = S.first(["weather"]).map((w) => w.id);
  assert.deepEqual(ids, ["media", "calendar", "notifications", "apps", "devicebattery"]);
});

test("a widget newer than the saved layout joins it once", () => {
  const old = { version: 1, widgets: [at("a", "S", 0, 0)] };
  assert.deepEqual(
    S.parse(old).map((w) => w.id),
    ["a", "devicebattery"],
  );
  const removed = S.pack([at("a", "S", 0, 0)], []);
  assert.deepEqual(
    S.parse(removed).map((w) => w.id),
    ["a"],
  );
});
