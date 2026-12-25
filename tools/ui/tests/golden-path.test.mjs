// Every committed golden sits where goldenFile looks for it.
import assert from "node:assert/strict";
import { readdirSync } from "node:fs";
import { basename, join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { goldenFile } from "../lib/golden.mjs";

for (const set of ["shell", "storybook"]) {
  test(`${set} goldens resolve through goldenFile`, () => {
    const root = fileURLToPath(new URL(`../goldens/${set}/`, import.meta.url));
    const pngs = readdirSync(root, { recursive: true }).filter((f) => f.endsWith(".png"));
    assert.ok(pngs.length > 0);
    for (const file of pngs) assert.equal(goldenFile(set, basename(file, ".png")), join(root, file));
  });
}
