// A plugin's texts (shell/services/plugins/texts.js): language fallback, plurals and the manifest's own words.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const file = new URL("../../shell/services/plugins/texts.js", import.meta.url);
const source = readFileSync(file, "utf8").replace(".pragma library", "");
const { text, manifest, setting } = new Function(`${source}; return { text, manifest, setting };`)();

const TEXTS = {
  en: { hi: "Hi", bye: "Bye", lit: { one: "%n lamp", other: "%n lamps" }, "manifest.name": "Lamps" },
  "pt-BR": { hi: "Oi", lit: { one: "%n lâmpada", other: "%n lâmpadas" }, "manifest.settings.loud.label": "Alto" },
};

test("the interface's language, then English, then the key", () => {
  assert.equal(text(TEXTS, "pt_BR", "hi"), "Oi");
  assert.equal(text(TEXTS, "pt_BR", "bye"), "Bye");
  assert.equal(text(TEXTS, "es", "hi"), "Hi");
  assert.equal(text({ en: { hi: "Hi" }, pt: { hi: "Olá" } }, "pt_BR", "hi"), "Olá");
  assert.equal(text(undefined, "en", "hi"), "hi");
});

test("plural forms follow the language", () => {
  assert.deepEqual(
    [0, 1, 2].map((n) => text(TEXTS, "pt_BR", "lit", n)),
    ["0 lâmpada", "1 lâmpada", "2 lâmpadas"],
  );
  assert.equal(text(TEXTS, "en", "lit", 0), "0 lamps");
});

test("the manifest's text is translated only where the plugin has it", () => {
  assert.equal(manifest(TEXTS, "pt_BR", "description", "Lights"), "Lights");
  const loud = { key: "loud", label: "Loud", description: "", choices: [{ value: "no", label: "No" }], value: "no" };
  assert.deepEqual(setting(TEXTS, "pt_BR", loud), { ...loud, label: "Alto" });
  assert.equal(setting(TEXTS, "en", undefined), undefined);
});
