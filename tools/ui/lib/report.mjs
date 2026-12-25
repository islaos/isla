// What a failed check leaves in the job output: annotations, which survive a lost step log, and the end of the sandbox's logs.
import { readFileSync } from "node:fs";

const LOGS = ["quickshell.log", "hyprland.log", "dbus.log", "input.log"];
const LINES = 60;

const escape = (text) => text.replaceAll("%", "%25").replaceAll("\r", "%0D").replaceAll("\n", "%0A");

/** One GitHub annotation; silent outside CI. */
export function annotate(text) {
  if (process.env.CI) console.log(`::error::${escape(text)}`);
}

// Prefixed, so nothing in a log can read as a workflow command.
function tail(file) {
  try {
    const lines = readFileSync(file, "utf8")
      .trimEnd()
      .split(/\r\n|\r|\n/);
    return lines.slice(-LINES).map((line) => `  | ${line.slice(0, 400)}`);
  } catch {
    return ["  | (no such log)"];
  }
}

/** Prints the last lines of every log in the sandbox folder `dir`. */
export function dumpLogs(dir) {
  for (const name of LOGS) console.log([`--- ${name}, last ${LINES} lines`, ...tail(`${dir}/${name}`)].join("\n"));
}
