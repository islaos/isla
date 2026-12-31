// Tests shell/services/profiles/{rules,game-rules}.js: what a profile captures, the order and the skips of its writes, and which profile the running games ask for.
//
// Usage: node --test tools/profiles/rules-test.mjs (the flake check
// profile-rules runs it). It loads the files as QML would, `.pragma library`
// files of plain functions.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const load = (name, names) => {
  const path = fileURLToPath(new URL(`../../shell/services/profiles/${name}`, import.meta.url));
  const source = readFileSync(path, "utf8").replace(".pragma library", "");
  return new Function(`${source}\nreturn { ${names} };`)();
};
const W = load("rules.js", "capture, plan, matches");
const G = load("game-rules.js", "key, order, profileFor, named");

const c = (value, extra = {}) => ({ kind: "range", value, ...extra });
const monitor = () => ({
  brightness: c(50),
  contrast: c(50),
  gamma: c(0),
  gameMode: c("off"),
  colorPreset: c("srgb"),
  redGain: c(50),
});
const ids = (plan) => plan.writes.map((w) => w.id);

test("never the microphone or the mouse's memory", () => {
  const got = W.capture({ h: { micMute: c(true), onboardProfile: c(true), sidetone: c(3), x: c(null) } });
  assert.deepEqual(got, { h: { sidetone: 3 } });
  assert.deepEqual(W.plan({ h: { micMute: false } }, { h: { micMute: c(true) } }).writes, []);
});

test("only what differs, game mode and preset first", () => {
  const plan = W.plan({ m: { brightness: 70, colorPreset: "user", redGain: 40, gameMode: "off" } }, { m: monitor() });
  assert.deepEqual(ids(plan), ["colorPreset", "brightness", "redGain"]);
  assert.deepEqual(W.plan({ m: W.capture({ m: monitor() }).m }, { m: monitor() }).writes, []);
});

test("a game mode drops what it brings, gains need the user preset", () => {
  const values = { gamma: 3, contrast: 70, redGain: 10, colorPreset: "srgb", gameMode: "fps" };
  assert.deepEqual(ids(W.plan({ m: values }, { m: monitor() })), ["gameMode"]);
});

test("leaving a game mode writes what it had taken", () => {
  const now = { ...monitor(), gameMode: c("fps") };
  assert.deepEqual(ids(W.plan({ m: { gameMode: "off", gamma: 0, contrast: 50 } }, { m: now })), [
    "gameMode",
    "gamma",
    "contrast",
  ]);
});

test("absent and blocked are skipped", () => {
  const plan = W.plan({ gone: { a: 1 }, m: { dpi: 800 } }, { m: { dpi: c(400, { blockedBy: "onboardProfile" }) } });
  assert.deepEqual(plan.writes, []);
  assert.deepEqual(
    plan.skipped.map((s) => s.id),
    ["", "dpi"],
  );
});

test("a hand change ends the match, a moot value does not", () => {
  const values = { m: { gameMode: "fps", gamma: 3 } };
  assert.equal(W.matches(values, { m: { gameMode: c("fps"), gamma: c(1) } }), true);
  assert.equal(W.matches(values, { m: { gameMode: c("off") } }), false);
});

test("the last started wins, the exception over the default", () => {
  const a = { exe: "a", wine: true };
  const b = { exe: "b", wine: false };
  assert.deepEqual(G.order([], [b]).concat(), ["b|native"]);
  assert.deepEqual(G.order(["b|native"], [a, b]), ["b|native", "a|wine"]);
  const state = { fallback: "p1", games: { "a|wine": "", "b|native": "gone" } };
  assert.equal(G.profileFor(state, "a|wine", [a, b], ["p1"]), "");
  assert.equal(G.profileFor(state, "b|native", [a, b], ["p1"]), "p1");
  assert.equal(G.profileFor(state, "a|wine", [], ["p1"]), "p1");
  assert.equal(G.named({ fallback: "gone", games: {} }, [a], ["p1"]), false);
});
