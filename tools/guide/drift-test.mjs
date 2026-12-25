// Tests tools/guide/drift-check.mjs: the shell as it is passes, and each kind of drift planted in a copy of one file (a new bind, a key no bind defines, a new IPC function, a feature with no action or an unknown glyph) fails with its own line.
//
// Usage: node tools/guide/drift-test.mjs (the flake check features-guide
// runs it after the check itself). The plants are text overrides, so no
// file is written.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { binds, check, combo } from "./drift-check.mjs";

const root = fileURLToPath(new URL("../..", import.meta.url));
const read = (rel) => readFileSync(root + rel, "utf8");
const conf = "modules/hyprland.lua";
const registry = "shell/services/guide/feature-list.js";
const actions = "shell/services/guide/FeatureMap.qml";

function fails(overrides, pattern, what) {
  const problems = check(root, overrides);
  assert.ok(
    problems.some((p) => pattern.test(p)),
    what + ": expected a line matching " + pattern + ", got:\n" + problems.join("\n"),
  );
}

assert.deepEqual(check(root), [], "the shell as it is has no drift");

const bound = binds(read).map((b) => b.combo);
assert.ok(
  bound.includes("SUPER SHIFT, D") && bound.includes(", Print") && bound.includes("SUPER, L"),
  "binds from the table of hyprland.lua are read",
);
assert.equal(combo("$mainMod SHIFT", " comma"), "SUPER SHIFT, comma");
assert.equal(combo("SHIFT ALT", "R"), "ALT SHIFT, R");

fails(
  {
    [conf]:
      read(conf) + '\nhl.bind(mainMod .. " + SHIFT + F12", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleFiles"))\n',
  },
  /^SUPER SHIFT, F12 \(modules\/hyprland\.lua:\d+\) has no feature/,
  "a planted bind",
);

fails(
  { [registry]: read(registry).replace('["SUPER SHIFT, D"]', '["SUPER SHIFT, F11"]') },
  /^feature "annotate" names SUPER SHIFT, F11, which no bind/,
  "a key no bind defines",
);

const notes = "shell/glances/notes/NotesIpc.qml";
fails(
  {
    [notes]: read(notes).replace(
      "function toggle(): void {",
      "function wipe(): void {\n        }\n\n        function toggle(): void {",
    ),
  },
  /^IPC isla-notes wipe \(shell\/glances\/notes\/NotesIpc\.qml:\d+\) has no feature/,
  "a planted IPC function",
);

fails(
  { [actions]: read(actions).replace(/^ {12}annotate: .*\n/m, "") },
  /^feature "annotate" has no action/,
  "a feature with no action",
);

fails(
  { [registry]: read(registry).replace('"pen", ["SUPER SHIFT, D"]', '"quill", ["SUPER SHIFT, D"]') },
  /^feature "annotate" has glyph "quill"/,
  "an unknown glyph",
);

console.log("features-guide: drift-check passes the shell and fails each planted drift");
