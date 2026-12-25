// Golden images: compare a fresh shot against the stored one, write a diff image, or update the golden.
import { existsSync, mkdirSync, readFileSync, writeFileSync, copyFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { decode, encode } from "./png.mjs";
import { compare } from "./diff.mjs";

export const TOLERANCE = 12;

const GOLDENS = fileURLToPath(new URL("../goldens/", import.meta.url));
const APPS = ["calendar", "files", "mail", "settings"];
const PT_BR = { card: "cards", control: "control", filled: "filled", settings: "settings" };

/**
 * The golden PNG of a shell state or a story (`set`: "shell" or "storybook"). A story sits
 * under its title's first word; a shell state under apps/ or island/, a pt-BR one under
 * pt-br/ and its group.
 */
export function goldenFile(set, name) {
  let folder = name.split("-")[0];
  if (set === "shell") folder = APPS.includes(name) ? "apps" : "island";
  if (set === "shell" && name.startsWith("pt-br-")) folder = `pt-br/${PT_BR[name.split("-")[2]] ?? "island"}`;
  return join(GOLDENS, set, folder, `${name}.png`);
}

const load = (file) => decode(readFileSync(file));

function save(file, data) {
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, data);
}

/**
 * Checks `shot` against `golden`. `update` rewrites the golden instead.
 * Returns { ok, percent, note } and writes `<diffDir>/<name>.diff.png` on a mismatch.
 */
export function checkGolden({ name, shot, golden, diffDir, maxPercent, update }) {
  if (update) {
    mkdirSync(dirname(golden), { recursive: true });
    copyFileSync(shot, golden);
    return { ok: true, percent: 0, note: "golden updated" };
  }
  if (!existsSync(golden)) return { ok: false, percent: 100, note: "no golden, run with --update" };
  const r = compare(load(golden), load(shot), TOLERANCE);
  if (r.image && r.percent > 0) save(`${diffDir}/${name}.diff.png`, encode(r.image));
  const note = r.sized ? `${r.percent.toFixed(2)}% differ (max ${maxPercent}%)` : "size changed";
  return { ok: r.percent <= maxPercent, percent: r.percent, note };
}

/** The percentage of pixels two PNG files differ by, or null when either is missing or sizes differ. */
export function distance(fileA, fileB) {
  if (!existsSync(fileA) || !existsSync(fileB)) return null;
  const r = compare(load(fileA), load(fileB), TOLERANCE * 2);
  return r.sized ? r.percent : null;
}

/** Reads a JSON file, `fallback` when it does not exist. */
export function readJson(file, fallback) {
  return existsSync(file) ? JSON.parse(readFileSync(file, "utf8")) : fallback;
}

export function writeJson(file, value) {
  save(file, `${JSON.stringify(value, null, 2)}\n`);
}
