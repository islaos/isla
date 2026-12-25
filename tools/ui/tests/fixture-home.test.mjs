// The fixture home keeps host files and disk sizes out of the goldens.
import assert from "node:assert/strict";
import { rmSync, statSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { fixtureHome, hostFreeEnv } from "../lib/fixture-home.mjs";

test("the fixture home has invented files with fixed dates", () => {
  const home = fixtureHome();
  try {
    for (const path of ["Documents/report.pdf", "Documents"]) {
      assert.equal(statSync(join(home, path)).mtime.getUTCFullYear(), 2024);
    }
  } finally {
    rmSync(home, { recursive: true, force: true });
  }
});

test("the sandbox gets the fixture home and a fake disk size", () => {
  const before = process.env.ISLA_FILES_BIN;
  try {
    delete process.env.ISLA_FILES_BIN;
    assert.deepEqual(hostFreeEnv("/h"), [
      "--env",
      "HOME=/h",
      "--env",
      "ISLA_FILES_FAKE_SPACE=320000000000:500000000000",
    ]);
    process.env.ISLA_FILES_BIN = "/bin/files";
    assert.equal(hostFreeEnv("/h").at(-1), "ISLA_FILES_BIN=/bin/files");
  } finally {
    if (before === undefined) delete process.env.ISLA_FILES_BIN;
    else process.env.ISLA_FILES_BIN = before;
  }
});
