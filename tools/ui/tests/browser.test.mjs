// Unit tests for the agent-browser session (node --test tools/ui/tests), against a fake agent-browser.
import test from "node:test";
import assert from "node:assert/strict";
import { Browser } from "../lib/browser.mjs";

/** A session whose page takes the size it is given only from the `works`th try on. */
function session(works) {
  const br = new Browser("fake");
  let tries = 0;
  br.cmd = (name, ...args) => {
    if (name === "set") return { code: ++tries < works ? 1 : 0, out: "", err: "not ready" };
    assert.equal(name, "eval", args.join(" "));
    const size = tries < works ? [1280, 720] : [1440, 900];
    return { code: 0, out: JSON.stringify(JSON.stringify(size)), err: "" };
  };
  return { br, tries: () => tries };
}

test("viewport tries again until the page has the size", async () => {
  const { br, tries } = session(3);
  await br.viewport(1440, 900, { step: 1 });
  assert.equal(tries(), 3);
});

test("viewport fails loudly when the page never gets the size", async () => {
  const { br } = session(Infinity);
  await assert.rejects(br.viewport(1440, 900, { tries: 2, step: 1 }), /fake: viewport not set: not ready/);
});
