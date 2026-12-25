// Drives one isla-sandbox: start it with the dev hooks on, call its IPC, take shots, stop it.
import { mkdirSync, rmSync } from "node:fs";
import { fixtureHome, hostFreeEnv } from "./fixture-home.mjs";
import { dumpLogs } from "./report.mjs";
import { run, until } from "./run.mjs";

const BIN = process.env.ISLA_SANDBOX_BIN || "isla-sandbox";

// Sandboxes this run booted and has not stopped: Ctrl-C takes them down with their homes.
// Registered on import, so a signal during the blocking `start` is held until they are listed.
const live = new Set();
for (const signal of ["SIGINT", "SIGTERM"]) {
  process.on(signal, () => {
    for (const sb of live) sb.stop();
    process.exit(130);
  });
}

// The goldens are English whatever the host speaks, and Isla.I18n alone joins the import
// path (ISLA_I18N_QML, set by the ui-check app): the other native modules would change them.
function languageEnv() {
  const qml = process.env.ISLA_I18N_QML;
  const env = ["LC_ALL=", "LC_MESSAGES=C.UTF-8"];
  if (qml) env.push(`QML_IMPORT_PATH=${[qml, process.env.QML_IMPORT_PATH].filter(Boolean).join(":")}`);
  return env.flatMap((pair) => ["--env", pair]);
}

function launch(config, flags) {
  const home = fixtureHome();
  const args = ["start", config, ...flags, ...languageEnv(), ...hostFreeEnv(home)];
  const r = run(BIN, args, { env: { ...process.env, ISLA_DEV: "1" }, timeout: 120000 });
  const dir = /ISLA_SANDBOX=[\x22\x27]?([^\x22\x27\s]+)/.exec(r.out)?.[1];
  if (!dir) {
    rmSync(home, { recursive: true, force: true });
    throw new Error(`sandbox did not start: ${r.err || r.out}`);
  }
  const sb = new Sandbox(dir, true, home);
  live.add(sb);
  return sb;
}

export class Sandbox {
  constructor(dir, owned, home) {
    this.dir = dir;
    this.owned = owned;
    this.home = home;
  }

  /** Starts a sandbox on `config` with `flags` (or attaches to ISLA_SANDBOX) and waits until the dev IPC answers. */
  static async start(config, flags = []) {
    const attached = process.env.ISLA_SANDBOX;
    const sb = attached ? new Sandbox(attached, false) : launch(config, flags);
    try {
      return await sb.ready();
    } catch (e) {
      sb.stop();
      throw e;
    }
  }

  async ready() {
    const ok = await until(() => this.ipc("isladevstate", "reset") === "ok", 90000, 500);
    if (!ok)
      throw (dumpLogs(this.dir), new Error("sandbox dev IPC never answered (is ISLA_DEV=1 set on the running shell?)"));
    return this;
  }

  /** Any isla-sandbox command: sb("move", 100, 100). */
  sb(...args) {
    return run(BIN, ["-s", this.dir, ...args.map(String)]);
  }

  /** One IPC call; returns the trimmed stdout. */
  ipc(target, fn, ...args) {
    return this.sb("qs", "ipc", "call", target, fn, ...args).out;
  }

  /** IPC returning JSON. */
  json(target, fn, ...args) {
    return JSON.parse(this.ipc(target, fn, ...args));
  }

  /** The deck's geometry and carousel state on a monitor. */
  deck(screen = "DP-2") {
    return this.json("isladev", "deckState", screen);
  }

  /** Screenshot of a region ("x,y wxh" relative to the monitor) into `file`. */
  shot(file, region, monitor = "DP-2") {
    const dir = file.slice(0, file.lastIndexOf("/"));
    mkdirSync(dir, { recursive: true });
    const r = this.sb("shot", monitor, ...(region ? [region] : []), file);
    if (r.code) throw new Error(`shot failed: ${r.err}`);
  }

  /** Stops a sandbox this run started; an attached one is left alone. */
  stop() {
    live.delete(this);
    if (this.owned) this.sb("stop");
    if (this.home) rmSync(this.home, { recursive: true, force: true });
  }
}
