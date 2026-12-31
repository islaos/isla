#!/usr/bin/env node
// Renders every story of the built Storybook with agent-browser, fails on page errors or an empty root, and diffs key stories with golden shots.
//
// Usage: storybook-check.mjs [--update] [--only ID] [--dist DIR] [--jobs N] [--smoke | --shots]
//   --dist    the built Storybook (default: `nix build .#storybook`, or ISLA_STORYBOOK_DIST)
//   --update  rewrite the story goldens (tools/ui/goldens/storybook) instead of comparing
//   --jobs    parallel browser sessions (default: one per CPU, at most 4)
import { mkdtempSync, readFileSync } from "node:fs";
import { availableParallelism, tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { Browser } from "./lib/browser.mjs";
import { serve } from "./lib/server.mjs";
import { parseArgs, run } from "./lib/run.mjs";
import { checkGolden, goldenFile } from "./lib/golden.mjs";
import { annotate } from "./lib/report.mjs";
import { SNAPSHOTS } from "./snapshots.mjs";
import { VIEWPORT } from "./states.mjs";

const HERE = dirname(fileURLToPath(import.meta.url));
const MAX_PERCENT = 0.3; // of pixels, against the story golden

function distDir(given) {
  if (given) return resolve(given);
  if (process.env.ISLA_STORYBOOK_DIST) return process.env.ISLA_STORYBOOK_DIST;
  const r = run("nix", ["build", "--no-link", "--print-out-paths", `${join(HERE, "..", "..")}#storybook`], {
    timeout: 600000,
  });
  if (r.code) throw new Error(`nix build .#storybook failed: ${r.err}`);
  return r.out.split("\n").pop();
}

async function smoke(br, base, id) {
  const s = await br.openStory(base, id);
  const errors = await br.errors();
  const problems = [];
  if (s.n === 0) problems.push("empty root");
  if (/sb-show-errordisplay/.test(s.c)) problems.push("story threw");
  if (/sb-show-nopreview/.test(s.c)) problems.push("no such story");
  if (errors) problems.push(`page errors: ${errors.split("\n")[0].slice(0, 160)}`);
  return problems;
}

async function snapshot(br, base, id, o) {
  const shot = join(o.out, `${id}.png`);
  await br.openStory(base, id);
  if (!(await br.screenshot(shot))) return ["screenshot failed"];
  const golden = goldenFile("storybook", id);
  const g = checkGolden({ name: id, shot, golden, diffDir: o.out, maxPercent: MAX_PERCENT, update: o.update });
  return g.ok ? [] : [g.note];
}

/** Runs `fn(item)` over `items` with `jobs` workers; collects [id, problems] pairs. */
async function pool(items, jobs, fn) {
  const queue = [...items],
    results = [];
  const worker = async (n) => {
    const br = new Browser(`isla-sb-${process.pid}-${n}`);
    await br.viewport(...VIEWPORT);
    for (let id = queue.shift(); id; id = queue.shift()) results.push([id, await fn(br, id)]);
    await br.close();
  };
  await Promise.all(Array.from({ length: jobs }, (_, n) => worker(n)));
  return results;
}

async function main() {
  const { flags, opts } = parseArgs(process.argv.slice(2), ["--only", "--dist", "--jobs"]);
  const dist = distDir(opts.get("--dist"));
  const index = JSON.parse(readFileSync(join(dist, "index.json"), "utf8")).entries;
  const only = opts.get("--only");
  const jobs = Number(opts.get("--jobs") || Math.min(4, availableParallelism()));
  const o = { update: flags.has("--update"), out: mkdtempSync(join(tmpdir(), "isla-sb-")) };
  const server = await serve(dist);
  const failures = [];
  try {
    const ids = Object.keys(index).filter((id) => index[id].type === "story" && (!only || id === only));
    const snaps = SNAPSHOTS.filter((id) => index[id] && (!only || id === only));
    const report = (kind, results) =>
      results.forEach(([id, p]) => p.length && failures.push(`${kind} ${id}: ${p.join("; ")}`));
    if (!flags.has("--shots") && !o.update)
      report("render", await pool(ids, jobs, (b, id) => smoke(b, server.url, id)));
    if (!flags.has("--smoke")) report("shot", await pool(snaps, jobs, (b, id) => snapshot(b, server.url, id, o)));
    const smoked = !flags.has("--shots") && !o.update;
    console.log(
      `storybook-check: ${smoked ? ids.length : 0} stories rendered, ${snaps.length} shots ${o.update ? "updated" : "compared"}; diffs in ${o.out}`,
    );
  } finally {
    server.close();
  }
  failures.forEach((f) => console.log(`FAIL ${f}`));
  failures.slice(0, 10).forEach(annotate);
  process.exit(failures.length ? 1 : 0);
}

main().catch((e) => (annotate(e.message), console.error(`storybook-check: ${e.message}`), process.exit(2)));
