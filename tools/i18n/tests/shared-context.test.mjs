// qsTr's context is the file's base name, so namesake files share translations: each shared source is listed here once.
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { basename, join } from "node:path";
import { fileURLToPath } from "node:url";
import { test } from "node:test";

// Sources that mean the same thing, gender included, in every file that shares them.
const same = [
  "PasswordField|Password|",
  "RowMeta|invite|",
  "RowMeta|overlap|",
  "actions|Turn off|",
  "actions|Turn on|",
  "words|Can't be played|",
  "words|No keyring is running, so the key can't be saved.|",
  "words|Not a video|",
  "words|Over 1 GB|",
  "words|Playing|",
  "words|The next page failed to load. Wait a moment, then try again.|",
  "words|The search failed. Wait a moment, then search again.|",
  "words|Too large to play|",
  "words|Turning off|",
];
const call = /\b(?:qsTr|QT_TR_NOOP)\(\s*"((?:[^"\\]|\\.)*)"(?:\s*,\s*"([^"]*)")?/g;

// Directory entries do not follow symlinks, so the dev trees that link back are walked once.
function sources(dir) {
  return readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) return sources(path);
    return entry.isFile() && /\.(qml|js)$/.test(entry.name) ? [path] : [];
  });
}

function shared(files) {
  const seen = new Map();
  for (const file of files) {
    const context = basename(file).replace(/\.\w+$/, "");
    for (const [, source, comment = ""] of readFileSync(file, "utf8").matchAll(call)) {
      const key = `${context}|${source}|${comment}`;
      seen.set(key, (seen.get(key) ?? new Set()).add(file));
    }
  }
  return [...seen].filter(([, where]) => where.size > 1).map(([key]) => key);
}

test("namesake files only share a translation that fits both", () => {
  const shell = fileURLToPath(new URL("../../../shell", import.meta.url));
  assert.deepEqual(shared(sources(shell)).sort(), same);
});
