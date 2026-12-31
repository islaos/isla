// Unit tests for the UI checks' process helpers (node --test tools/ui/tests).
import test from "node:test";
import assert from "node:assert/strict";
import { parseArgs, run, runAsync, shardOf, until } from "../lib/run.mjs";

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

test("runAsync answers as run does, and two of them overlap", async () => {
  const script = "console.log(' out '); console.error('err'); process.exit(3)";
  assert.deepEqual(await runAsync(process.execPath, ["-e", script]), { code: 3, out: "out", err: "err" });
  assert.equal((await runAsync("/no/such/program")).code, 1);
  const order = [];
  const slow = runAsync(process.execPath, ["-e", "setTimeout(() => {}, 1500)"]).then(() => order.push("slow"));
  const quick = runAsync(process.execPath, ["-e", ""]).then(() => order.push("quick"));
  await Promise.all([slow, quick]);
  assert.deepEqual(order, ["quick", "slow"]);
});

test("shards cover the list once, and a bad one is refused", () => {
  const list = ["a", "b", "c", "d", "e"];
  assert.deepEqual(shardOf(list), list);
  assert.deepEqual([...shardOf(list, "1/2"), ...shardOf(list, "2/2")].sort(), list);
  for (const bad of ["0/2", "3/2", "1", "a/b", ""]) assert.throws(() => shardOf(list, bad), /--shard/);
});
