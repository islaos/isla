// Unit tests for the UI checks' process helpers (node --test tools/ui/tests).
import test from "node:test";
import assert from "node:assert/strict";
import { parseArgs, run, until } from "../lib/run.mjs";

test("parseArgs splits flags, valued options and bare arguments", () => {
  const { flags, opts, rest } = parseArgs(["--flows", "--only", "a", "b"], ["--only"]);
  assert.deepEqual([...flags], ["--flows"]);
  assert.deepEqual([...opts], [["--only", "a"]]);
  assert.deepEqual(rest, ["b"]);
});

test("until returns the first truthy value, or null when time is up", async () => {
  let calls = 0;
  assert.equal(await until(() => ++calls === 3 && "yes", 100, 1), "yes");
  assert.equal(await until(() => false, 3, 1), null);
});

test("run reports the exit code and trimmed output without throwing", () => {
  const r = run(process.execPath, ["-e", "console.log(' out '); console.error('err'); process.exit(3)"]);
  assert.deepEqual(r, { code: 3, out: "out", err: "err" });
});
