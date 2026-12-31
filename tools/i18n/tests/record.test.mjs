// What the views say about a recording: its line is one sentence per audio choice, and only the shell's own reasons are translated.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { qt } from "../texts.mjs";

const source = readFileSync(
  new URL("../../../shell/services/recorder/record-state.js", import.meta.url),
  "utf8",
).replace(/^\.(pragma|import).*$/gm, "");
const Names = { isolate: (name) => name, safe: (name, other) => name || other };
const load = (language) => {
  const { qsTrId, QT_TRID_NOOP } = qt(language);
  const run = new Function("qsTrId", "QT_TRID_NOOP", "Names", `${source}\nreturn { line, said, note, ENDED };`);
  return run(qsTrId, QT_TRID_NOOP, Names);
};

test("the recording's line names the source and the audio", () => {
  const { line } = load();
  assert.equal(line({ monitor: "DP-2", region: false, audio: "none" }), "DP-2");
  assert.equal(line({ monitor: "DP-2", region: true, audio: "mic" }), "Region on DP-2, with mic");
});

test("only the shell's own reason is translated", () => {
  const { said, note, ENDED } = load("pt-BR");
  assert.equal(note(null).error, ENDED);
  assert.equal(load().said(ENDED), "The recording ended");
  assert.equal(said(ENDED), "A gravação terminou");
  assert.equal(said("gsr: no space left"), "gsr: no space left");
});
