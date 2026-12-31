// Small process helpers shared by the UI checks: run a command, wait, find free ports.
import { execFile, spawnSync } from "node:child_process";

/** Runs a command and returns { code, out, err }; never throws on a non-zero exit. */
export function run(cmd, args = [], opts = {}) {
  const r = spawnSync(cmd, args, { encoding: "utf8", timeout: opts.timeout ?? 60000, ...opts });
  return { code: r.status ?? 1, out: (r.stdout || "").trim(), err: (r.stderr || "").trim() };
}

/** As `run`, leaving the process free meanwhile, so several can run at once. */
export const runAsync = (cmd, args = [], opts = {}) =>
  new Promise((done) =>
    execFile(cmd, args, { encoding: "utf8", timeout: 60000, maxBuffer: Infinity, ...opts }, (e, out, err) =>
      done({ code: e ? (Number.isInteger(e.code) ? e.code : 1) : 0, out: out.trim(), err: err.trim() }),
    ),
  );

/** Sleeps `ms` milliseconds. */
export const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

/** Polls `fn` until it returns something truthy or `ms` passes; returns the value or null. */
export async function until(fn, ms = 10000, step = 100) {
  for (let t = 0; t < ms; t += step) {
    const v = await fn();
    if (v) return v;
    await sleep(step);
  }
  return null;
}

/** Parses `--flag`, `--key value` and bare arguments: { flags: Set, opts: Map, rest: [] }. */
export function parseArgs(argv, withValue = []) {
  const flags = new Set(),
    opts = new Map(),
    rest = [];
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (!a.startsWith("--")) rest.push(a);
    else if (withValue.includes(a)) opts.set(a, argv[++i]);
    else flags.add(a);
  }
  return { flags, opts, rest };
}

/** The `i`th of `n` even shares of `list`, for a spec "i/n" (1/3, 2/3, 3/3); all of it without one. */
export function shardOf(list, spec) {
  if (spec === undefined) return list;
  const [, i, n] = (/^([1-9]\d*)\/([1-9]\d*)$/.exec(spec) || []).map(Number);
  if (!(i <= n)) throw new Error(`--shard takes I/N with I from 1 to N, not ${spec}`);
  return list.filter((_, at) => at % n === i - 1);
}
