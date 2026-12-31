// The menu head's sentences: one translated whole, the bold part wherever the language puts it.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const read = (name) =>
  readFileSync(new URL(`../../../shell/services/i18n/${name}.js`, import.meta.url), "utf8").replace(
    /^\.(pragma|import).*$/gm,
    "",
  );
const Fill = new Function(`${read("fill")}\nreturn { fill };`)();
const { split } = new Function("Fill", `${read("emphasis")}\nreturn { split };`)(Fill);

test("the marked part is bold and the rest is around it", () => {
  assert.deepEqual(split("%1, *%2* left", ["Tea", "04:12"]), { text: "Tea, ", bold: "04:12", tail: " left" });
  assert.deepEqual(split("*Stopped*: %1", ["Timer"]), { text: "", bold: "Stopped", tail: ": Timer" });
});

test("a value holding an asterisk stays itself", () => {
  assert.deepEqual(split("%1 *done*", ["5*5"]), { text: "5*5 ", bold: "done", tail: "" });
});

test("a huddle's first names are one sentence", () => {
  const source = readFileSync(new URL("../../../shell/glances/call/words.js", import.meta.url), "utf8").replace(
    /^\.(pragma|import).*$/gm,
    "",
  );
  const { names } = new Function("Fill", "qsTrId", `${source}\nreturn { names };`)(Fill, () => "%1 e %2");
  assert.equal(names([{ name: "Carla Souza" }]), "Carla");
  assert.equal(names([{ name: "Carla" }, { name: "Diego" }, { name: "Elisa %1" }]), "Carla, Diego e Elisa");
});
