// A golden never shows host data, and a run that fails or is interrupted leaves nothing behind.
import assert from "node:assert/strict";
import { spawn, spawnSync } from "node:child_process";
import { chmodSync, existsSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { until } from "../lib/run.mjs";

const at = (path) => fileURLToPath(new URL(path, import.meta.url));

// Runs `body` with a temp folder and an isla-sandbox stand-in that logs its calls.
async function withFake(script, body) {
  const tmp = mkdtempSync(join(tmpdir(), "isla-ui-test-"));
  const bin = join(tmp, "fake-sandbox");
  writeFileSync(bin, `#!/bin/sh\necho "$@" >>"${tmp}/calls"\n${script}\n`);
  chmodSync(bin, 0o755);
  const env = { ...process.env, TMPDIR: tmp, ISLA_SANDBOX_BIN: bin, ISLA_SANDBOX: "" };
  const start = `import(${JSON.stringify(at("../lib/sandbox.mjs"))}).then((m) => m.Sandbox.start("shell"))`;
  try {
    await body({ tmp, env, start });
  } finally {
    rmSync(tmp, { recursive: true, force: true });
  }
}

const homes = (tmp) => readdirSync(tmp).filter((name) => name.startsWith("isla-ui-home-"));
const calls = (tmp) => (existsSync(join(tmp, "calls")) ? readFileSync(join(tmp, "calls"), "utf8") : "");

test("a failed launch removes the fixture home", () =>
  withFake("exit 1", ({ tmp, env, start }) => {
    const r = spawnSync(process.execPath, ["-e", start], { env, encoding: "utf8" });
    assert.match(r.stderr, /sandbox did not start/);
    assert.deepEqual(homes(tmp), []);
  }));

test("Ctrl-C while waiting stops the sandbox and removes the home", () =>
  withFake('[ "$1" = start ] && echo "export ISLA_SANDBOX=/nowhere"', async ({ tmp, env, start }) => {
    const child = spawn(process.execPath, ["-e", start], { env, stdio: "ignore" });
    const exited = new Promise((done) => child.on("exit", done));
    assert.ok(await until(() => calls(tmp).includes("isladevstate")));
    child.kill("SIGINT");
    assert.equal(await exited, 130);
    assert.match(calls(tmp), /-s \/nowhere stop/);
    assert.deepEqual(homes(tmp), []);
  }));

test("--update refuses an attached sandbox", () => {
  const env = { ...process.env, ISLA_SANDBOX: "/nowhere" };
  const r = spawnSync(process.execPath, [at("../ui-check.mjs"), "--update"], { env, encoding: "utf8" });
  assert.equal(r.status, 2);
  assert.match(r.stderr, /--update cannot attach/);
});
