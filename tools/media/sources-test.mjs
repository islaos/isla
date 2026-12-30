// What plays, from fake players and tabs (shell/services/system/media/sources/sources.js).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const file = new URL("../../shell/services/system/media/sources/sources.js", import.meta.url);
const source = readFileSync(file, "utf8").replace(".pragma library", "");
const { pidOf, playing, current, windowOf } = new Function(
  `${source}; return { pidOf, playing, current, windowOf };`,
)();

const kind = () => "player";
const chrome = {
  dbusName: "org.mpris.MediaPlayer2.chromium.instance42",
  identity: "Chrome",
  trackTitle: "Two",
  isPlaying: true,
};
const mpv = { dbusName: "org.mpris.MediaPlayer2.mpv", identity: "mpv", trackTitle: "Film", isPlaying: true };
const tab = (id, title, on = true) => ({ pid: 42, id, title, site: "youtube.com", playing: on });
const titles = (list) => list.map((s) => s.title);

test("a player's process comes from its bus name", () => {
  assert.equal(pidOf(chrome.dbusName), 42);
  assert.equal(pidOf(mpv.dbusName), 0);
});

test("a browser's tabs stand in for its one player", () => {
  const list = playing([chrome, mpv], [tab(1, "One - YouTube"), tab(2, "Two - YouTube")], kind);
  assert.deepEqual(titles(list), ["One - YouTube", "Two - YouTube", "Film"]);
});

test("a browser without the extension is its player", () => {
  assert.deepEqual(titles(playing([chrome], [], kind)), ["Two"]);
});

test("what is shown is the tab the player names, paused too", () => {
  assert.equal(current(chrome, [tab(1, "One"), tab(2, "Two")], kind).tab.id, 2);
  assert.equal(current({ ...chrome, isPlaying: false }, [tab(1, "Other", false)], kind).tab.id, 1);
  assert.equal(current(mpv, [tab(1, "One")], kind).kind, "player");
  assert.equal(current(null, [], kind), null);
});

test("the window is the process's own that shows the title", () => {
  const windows = [
    { pid: 9, title: "Two" },
    { pid: 42, title: "One - Google Chrome" },
    { pid: 42, title: "Two - Google Chrome" },
  ];
  assert.equal(windowOf(windows, 42, "Two"), windows[2]);
  assert.equal(windowOf(windows, 42, "Three"), null);
  assert.equal(windowOf(windows, 42, ""), null);
});
