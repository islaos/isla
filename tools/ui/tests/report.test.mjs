// Unit tests for what a failed UI check prints (node --test tools/ui/tests).
import test from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { annotate, dumpLogs } from "../lib/report.mjs";

function printed(t, run) {
  const lines = [];
  t.mock.method(console, "log", (line) => lines.push(line));
  run();
  return lines.join("\n");
}

test("an annotation stays on one line, and only in CI", (t) => {
  const before = process.env.CI;
  t.after(() => (before === undefined ? delete process.env.CI : (process.env.CI = before)));
  process.env.CI = "true";
  assert.equal(
    printed(t, () => annotate("50%\r\nfailed")),
    "::error::50%25%0D%0Afailed",
  );
  delete process.env.CI;
  assert.equal(
    printed(t, () => annotate("quiet")),
    "",
  );
});

test("the end of each log is printed, prefixed so it cannot act as a command", (t) => {
  const dir = mkdtempSync(join(tmpdir(), "isla-report-"));
  t.after(() => rmSync(dir, { recursive: true }));
  const lines = Array.from({ length: 70 }, (_, i) => `line ${i}`);
  writeFileSync(join(dir, "quickshell.log"), [...lines, "::warning::x", "y".repeat(500)].join("\n"));
  const out = printed(t, () => dumpLogs(dir));
  assert.ok(!out.includes("line 11\n"), "older lines are cut");
  assert.match(out, /^  \| line 12$/m);
  assert.match(out, /^  \| ::warning::x$/m);
  assert.ok(out.includes(`  | ${"y".repeat(400)}\n--- hyprland.log`), "long lines are cut");
  assert.ok(out.includes("--- input.log, last 60 lines\n  | (no such log)"));
});
