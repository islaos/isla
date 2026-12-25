// A switch run's error: the shell's own words are translated when shown, another tool's stay as they came.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const source = readFileSync(new URL("../../../shell/services/nixos/switch-result.js", import.meta.url), "utf8").replace(
  /^\.(pragma|import).*$/gm,
  "",
);
const load = (qsTr) =>
  new Function("qsTr", "QT_TR_NOOP", `${source}\nreturn { errorOf, said, NOT_STARTED };`)(qsTr, (text) => text);

test("the shell's own errors are kept in English and translated when shown", () => {
  const { errorOf, said, NOT_STARTED } = load((text) => `pt:${text}`);
  const refused = errorOf({ code: 2 });
  assert.equal(refused, "The activation refused the new system. Nothing was switched.");
  assert.equal(said(refused), `pt:${refused}`);
  assert.equal(said(NOT_STARTED), "pt:The switch could not start.");
});

test("another tool's error stays as it came", () => {
  assert.equal(load(() => "?").said("error: builder failed"), "error: builder failed");
});
