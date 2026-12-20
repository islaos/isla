// Drives one isla-sandbox: start it with the dev hooks on, call its IPC, take shots, stop it.
import { mkdirSync } from "node:fs";
import { run, until } from "./run.mjs";

const BIN = process.env.ISLA_SANDBOX_BIN || "isla-sandbox";

export class Sandbox {
  constructor(dir, owned) {
    this.dir = dir;
    this.owned = owned;
  }

  /** Starts a sandbox on `config` (or attaches to ISLA_SANDBOX) and waits until the dev IPC answers. */
  static async start(config) {
    if (process.env.ISLA_SANDBOX) return new Sandbox(process.env.ISLA_SANDBOX, false).ready();
    const r = run(BIN, ["start", config], { env: { ...process.env, ISLA_DEV: "1" }, timeout: 120000 });
    const dir = /ISLA_SANDBOX=['"]?([^'"\s]+)/.exec(r.out)?.[1];
    if (!dir) throw new Error(`sandbox did not start: ${r.err || r.out}`);
    return new Sandbox(dir, true).ready();
  }

  async ready() {
    const ok = await until(() => this.ipc("isladevstate", "reset") === "ok", 90000, 500);
    if (!ok) throw new Error("sandbox dev IPC never answered (is ISLA_DEV=1 set on the running shell?)");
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
    if (this.owned) this.sb("stop");
  }
}
