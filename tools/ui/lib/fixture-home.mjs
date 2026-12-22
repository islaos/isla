// The sandbox's invented HOME and disk: no state shows the host's files or free space.
import { mkdirSync, mkdtempSync, utimesSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";

// The folder (or file) and its modification date. Past years print as a full date.
const FILES = [
  ["Desktop/notes.txt", "2024-03-04"],
  ["Documents/budget.csv", "2024-02-12"],
  ["Documents/report.pdf", "2024-01-22"],
  ["Downloads/manual.pdf", "2024-04-08"],
  ["Music/track.flac", "2024-05-06"],
  ["Pictures/landscape.jpg", "2024-06-10"],
  ["Projects/website/index.html", "2024-07-15"],
  ["Videos/clip.mp4", "2024-08-19"],
];
const GB = 1e9;

export function fixtureHome() {
  const home = mkdtempSync(join(tmpdir(), "isla-ui-home-"));
  for (const [file, date] of FILES) {
    const path = join(home, file);
    mkdirSync(dirname(path), { recursive: true });
    writeFileSync(path, "x".repeat(1024));
    const at = new Date(`${date}T12:00:00Z`);
    for (let p = path; p !== home; p = dirname(p)) utimesSync(p, at, at);
  }
  return home;
}

export function hostFreeEnv(home) {
  const env = [`HOME=${home}`, `ISLA_FILES_FAKE_SPACE=${320 * GB}:${500 * GB}`];
  if (process.env.ISLA_FILES_BIN) env.push(`ISLA_FILES_BIN=${process.env.ISLA_FILES_BIN}`);
  return env.flatMap((pair) => ["--env", pair]);
}
