// A shell .js file that imports anything imports every module it names: QML then hides the importer's own from it.
import assert from "node:assert/strict";
import { globSync, readFileSync } from "node:fs";
import { test } from "node:test";

const shell = new URL("../../../shell/", import.meta.url).pathname;

/** The modules `source` calls into (`Words.files(...)`) without importing or declaring them. */
function missing(source) {
  const imported = [...source.matchAll(/^\.import .* as (\w+)/gm)].map((m) => m[1]);
  if (imported.length === 0) return [];
  const code = source.replace(/"(?:\\.|[^"\\\n])*"/g, '""').replace(/^\s*\/\/.*$|\s\/\/.*$/gm, "");
  const called = [...code.matchAll(/(?<![\w.$])([A-Z]\w*[a-z]\w*)\.\w+\(/g)].map((m) => m[1]);
  const known = new Set([...imported, "Qt"]);
  return [...new Set(called)].filter((name) => !known.has(name) && !(name in globalThis));
}

test("a module named without its import is found", () => {
  assert.deepEqual(missing('.import "a.js" as Fill\nfunction f() { return Fill.x(Words.y()); }'), ["Words"]);
  assert.deepEqual(missing("function f() { return Words.y(); }"), []);
});

test("every shell file imports the modules it calls", () => {
  const found = globSync("**/*.js", { cwd: shell, exclude: (name) => name === "dev" || name === "js" })
    .map((file) => [file, missing(readFileSync(shell + file, "utf8"))])
    .filter(([, names]) => names.length > 0);
  assert.deepEqual(found, []);
});
