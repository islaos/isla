// The plugin host's pure rules (shell/services/plugins/rules.js): reload plan, file URLs, errors, backoff, launcher results.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const file = new URL("../../shell/services/plugins/rules.js", import.meta.url);
const source = readFileSync(file, "utf8").replace(".pragma library", "");
const rules = new Function(
  `${source}; return { key, plan, fileUrl, reason, backoff, results, listing, enabledIds, gate, setArgs, reported, options, same };`,
)();

const entry = (id, extra) => ({
  id,
  enabled: true,
  error: "",
  dir: `/p/${id}`,
  version: "1",
  glances: [{ id: "g", file: "G.qml" }],
  launcher: [],
  ipc: [],
  helper: [],
  ...extra,
});

test("an unchanged plugin is kept, whatever its objects' key order", () => {
  const loaded = { a: rules.key(entry("a")) };
  const plan = rules.plan(loaded, [entry("a", { glances: [{ file: "G.qml", id: "g" }] })]);
  assert.deepEqual([plan.drop, plan.add.length, plan.keep.length], [[], 0, 1]);
});

test("disabled, broken and gone plugins are dropped, changed ones reloaded", () => {
  const loaded = { a: rules.key(entry("a")), b: rules.key(entry("b")), c: "x", d: "y" };
  const plan = rules.plan(loaded, [entry("a", { enabled: false }), entry("b", { error: "bad" }), entry("c")]);
  assert.deepEqual(plan.drop, ["a", "b", "c", "d"]);
  assert.deepEqual(
    plan.add.map((e) => e.id),
    ["c"],
  );
});

test("a new enable reloads a plugin whose disable was never seen", () => {
  const loaded = { a: rules.key(entry("a", { since: 1 })) };
  assert.deepEqual(rules.plan(loaded, [entry("a", { since: 3 })]).drop, ["a"]);
});

test("a file URL escapes what a path may hold", () => {
  assert.equal(rules.fileUrl("/a b/#c.qml"), "file:///a%20b/%23c.qml");
});

test("a reason is one line, relative to the plugin", () => {
  assert.equal(rules.reason(new Error("file:///p/a/G.qml:2 bad\nmore"), "/p/a"), "G.qml:2 bad; more");
});

test("the helper's restarts back off, then stop", () => {
  assert.deepEqual([1, 2, 3, 4, 5, 6].map(rules.backoff), [1, 2, 4, 8, 16, -1]);
});

test("a source's answer is trimmed to five well formed rows", () => {
  const found = rules.results([null, { title: "" }, { title: "a\nb", score: 9000 }, ...Array(9).fill({ title: "t" })]);
  assert.equal(found.length, 5);
  assert.deepEqual([found[0].title, found[0].score], ["a b", 440]);
  assert.deepEqual(rules.results("nope"), []);
});

test("a listing that does not parse loads nothing", () => {
  for (const text of ["", '[{"a": NaN}]', "[1e", "{}"]) assert.deepEqual(rules.listing(text), []);
  const loaded = { a: rules.key(entry("a")) };
  assert.deepEqual(rules.plan(loaded, rules.listing("[NaN]")).drop, ["a"]);
});

test("an id plugins.json no longer enables is dropped, whatever the listing says", () => {
  const loaded = { a: rules.key(entry("a")), b: rules.key(entry("b")) };
  const entries = rules.gate([entry("a"), entry("b")], rules.enabledIds('{"enabled": ["b"]}'));
  assert.deepEqual(rules.plan(loaded, entries).drop, ["a"]);
  assert.deepEqual(rules.enabledIds('{"enabled": NaN}'), []);
  assert.deepEqual(rules.enabledIds("null"), []);
});

test("a changed setting's value may start with a dash", () => {
  assert.deepEqual(rules.setArgs("a", "n", -3), ["set", "--", "a", "n", "-3"]);
});

test("status reports the enabled and the broken plugins", () => {
  const entries = [entry("a"), entry("b", { enabled: false }), entry("c", { enabled: false, error: "bad" })];
  assert.deepEqual(
    rules.reported(entries).map((e) => e.id),
    ["a", "c"],
  );
});

test("a control's options are two to four, each with a value and a label", () => {
  const good = (value) => ({ value, label: value.toUpperCase(), glyph: "abcde" });
  assert.deepEqual(rules.options([good("a"), good("b")])[0], { value: "a", label: "A", glyph: "abcd" });
  assert.equal(rules.options(["a", "b", "c", "d", "e"].map(good)).length, 4);
  for (const list of [null, "ab", [], [good("a")], [good("a"), null, { value: 1, label: "x" }, { value: "x" }]])
    assert.deepEqual(rules.options(list), []);
});

test("a changed control or view file reloads the plugin", () => {
  for (const kind of ["controls", "views"]) {
    const files = (file) => ({ [kind]: [{ id: "c", file }] });
    assert.notEqual(rules.key(entry("a", files("A.qml"))), rules.key(entry("a", files("B.qml"))));
  }
  assert.equal(rules.same([1, 2], [1, 2]), true);
  assert.equal(rules.same([1, 2], [2, 1]), false);
});
