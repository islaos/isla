// A switch run's error: the shell's own words are translated when shown, another tool's stay as they came.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { qt } from "../texts.mjs";

const source = readFileSync(new URL("../../../shell/services/nixos/switch-result.js", import.meta.url), "utf8").replace(
  /^\.(pragma|import).*$/gm,
  "",
);
const load = (language) => {
  const { qsTrId, QT_TRID_NOOP } = qt(language);
  return new Function("qsTrId", "QT_TRID_NOOP", `${source}\nreturn { errorOf, said, NOT_STARTED };`)(
    qsTrId,
    QT_TRID_NOOP,
  );
};

test("the shell's own errors are kept as keys and translated when shown", () => {
  const { errorOf, said, NOT_STARTED } = load("pt-BR");
  const refused = errorOf({ code: 2 });
  assert.equal(load().said(refused), "The activation refused the new system. Nothing was switched.");
  assert.notEqual(said(refused), load().said(refused));
  assert.equal(load().said(NOT_STARTED), "The switch could not start.");
});

test("another tool's error stays as it came", () => {
  assert.equal(load("pt-BR").said("error: builder failed"), "error: builder failed");
});
