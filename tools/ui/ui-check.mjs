#!/usr/bin/env node
// The shell's UI regression check: drives an isla-sandbox through the named states and flows, compares shots with goldens and the mock.
//
// Usage: ui-check.mjs [--update] [--only NAME] [--states | --flows] [--shard I/N] [--config DIR]
//   --update   rewrite the shell goldens and the mock distances from this run
//   --only     one state or flow by name
//   --shard    the Ith of N even shares of the flows (CI runs each on a machine)
//   --config   the shell config (default: ../../shell)
// With ISLA_SANDBOX set it attaches to that sandbox and leaves it running.
import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { Sandbox } from "./lib/sandbox.mjs";
import { parseArgs, shardOf, sleep } from "./lib/run.mjs";
import { checkGolden, distance, goldenFile, readJson, writeJson } from "./lib/golden.mjs";
import { STATES, WINDOW, reset, specProblems } from "./states.mjs";
import { FLOWS, installBinds } from "./flows.mjs";
import { annotate, dumpLogs } from "./lib/report.mjs";
import { I18N_FAKE_STATES, I18N_FLOWS, I18N_STATES } from "./i18n.mjs";
import { SETTINGS_STATES } from "./i18n-settings.mjs";
import { GLANCE_FLOWS, GLANCE_STATES } from "./i18n-glances.mjs";

const HERE = dirname(fileURLToPath(import.meta.url));
const MOCK_FILE = join(HERE, "goldens", "shell", "mock.json");
const MAX_PERCENT = 0.8; // of pixels, against the shell golden
const MOCK_SLACK = 2; // points the distance to the mock may grow before it fails

async function runState(sb, state, o) {
  reset(sb);
  await sleep(1200);
  await state.setup({ sb });
  await sleep(state.settle ?? 1800);
  const shot = join(o.out, `${state.name}.png`);
  sb.shot(shot, WINDOW);
  await state.teardown?.({ sb });
  const golden = goldenFile("shell", state.name);
  const g = checkGolden({ name: state.name, shot, golden, diffDir: o.out, maxPercent: MAX_PERCENT, update: o.update });
  const problems = specProblems(sb, state).map((p) => `spec: ${p}`);
  const mock = state.story ? distance(shot, goldenFile("storybook", state.story)) : null;
  if (mock !== null) o.mock[state.name] = Number(mock.toFixed(2));
  const was = o.baseline[state.name];
  if (!o.update && mock !== null && was !== undefined && mock > was + MOCK_SLACK) {
    problems.push(`mock distance grew: ${mock.toFixed(1)}% (was ${was}%)`);
  }
  if (!g.ok) problems.push(g.note);
  const mockNote = mock === null ? "no mock shot" : `mock ${mock.toFixed(1)}%`;
  return { name: state.name, problems, line: `${g.note}; ${mockNote}` };
}

async function runFlow(sb, flow) {
  reset(sb);
  await sleep(1200);
  try {
    await flow.run(sb);
    return { name: flow.name, problems: [], line: flow.todo ? `ok; todo: ${flow.todo}` : "ok" };
  } catch (e) {
    return { name: flow.name, problems: [e.message], line: e.message };
  }
}

// The states that need the fake system services, in a sandbox of their own; an attached sandbox skips them.
async function runFaked(config, states, o) {
  if (!states.length || process.env.ISLA_SANDBOX) return [];
  const sb = await Sandbox.start(config, ["--with-system-fakes"]);
  const results = [];
  try {
    for (const s of states) results.push(await runState(sb, s, o));
  } finally {
    // Before the folder goes with the sandbox.
    if (results.length < states.length || results.some((r) => r.problems.length)) dumpLogs(sb.dir);
    sb.stop();
  }
  return results;
}

async function main() {
  const { flags, opts } = parseArgs(process.argv.slice(2), ["--only", "--shard", "--config"]);
  const config = resolve(opts.get("--config") || join(HERE, "..", "..", "shell"));
  const only = opts.get("--only");
  // An attached sandbox keeps its own HOME, whose folder names would end up in the goldens.
  if (flags.has("--update") && process.env.ISLA_SANDBOX)
    throw new Error("--update cannot attach to ISLA_SANDBOX; unset it");
  const flows = shardOf([...FLOWS, ...I18N_FLOWS, ...GLANCE_FLOWS], opts.get("--shard"));
  const o = {
    update: flags.has("--update"),
    out: mkdtempSync(join(tmpdir(), "isla-ui-")),
    mock: {},
    baseline: readJson(MOCK_FILE, {}),
  };
  const sb = await Sandbox.start(config);
  const results = [];
  let done = false;
  try {
    installBinds(sb, config);
    const pick = (list) => list.filter((x) => !only || x.name === only);
    if (!flags.has("--flows"))
      for (const s of pick([...STATES, ...I18N_STATES, ...GLANCE_STATES, ...SETTINGS_STATES]))
        results.push(await runState(sb, s, o));
    if (!flags.has("--states")) for (const f of pick(flows)) results.push(await runFlow(sb, f));
    if (!flags.has("--flows")) results.push(...(await runFaked(config, pick(I18N_FAKE_STATES), o)));
    done = true;
  } finally {
    if (!done || results.some((r) => r.problems.length)) dumpLogs(sb.dir);
    sb.stop();
  }
  if (o.update && !only) writeJson(MOCK_FILE, { ...o.mock });
  for (const r of results) console.log(`${r.problems.length ? "FAIL" : "ok  "} ${r.name}: ${r.line}`);
  const failed = results.filter((r) => r.problems.length);
  failed.forEach((r) => annotate(`${r.name}: ${r.line}; ${r.problems.join("; ")}`));
  console.log(`ui-check: ${results.length - failed.length}/${results.length} ok; shots and diffs in ${o.out}`);
  process.exit(failed.length ? 1 : 0);
}

main().catch((e) => (annotate(e.message), console.error(`ui-check: ${e.message}`), process.exit(2)));
