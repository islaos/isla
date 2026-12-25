// What the views say about a recording: its line is one sentence per audio choice, and only the shell's own reasons are translated.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const source = readFileSync(
  new URL("../../../shell/services/recorder/record-state.js", import.meta.url),
  "utf8",
).replace(/^\.(pragma|import).*$/gm, "");
const Names = { isolate: (name) => name, safe: (name, other) => name || other };
const load = (qsTr) =>
  new Function("qsTr", "QT_TR_NOOP", "Names", `${source}\nreturn { line, said, note, ENDED };`)(
    qsTr,
    (text) => text,
    Names,
  );

test("the recording's line names the source and the audio", () => {
  const { line } = load((text) => text);
  assert.equal(line({ monitor: "DP-2", region: false, audio: "none" }), "DP-2");
  assert.equal(line({ monitor: "DP-2", region: true, audio: "mic" }), "Region on DP-2, with mic");
});

test("only the shell's own reason is translated", () => {
  const { said, note, ENDED } = load((text) => `pt:${text}`);
  assert.equal(note(null).error, ENDED);
  assert.equal(said(ENDED), "pt:The recording ended");
  assert.equal(said("gsr: no space left"), "gsr: no space left");
});
