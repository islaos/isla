// The hardcoded text gate: which literals count as user-facing text.
import assert from "node:assert/strict";
import { test } from "node:test";
import { literals } from "../literals.mjs";
import { untranslated } from "../text-rule.mjs";

const found = (source) => untranslated(source).map((literal) => literal.value);

test("comments and regexes hold no literals", () => {
  const source = '// "Not this"\n/* "nor this" */\nconst a = /"no"/.test(b) ? "Yes" : \'two words\';';
  assert.deepEqual(
    literals(source).map((literal) => literal.value),
    ["Yes", "two words"],
  );
});

test("planted hardcoded text fails", () => {
  assert.deepEqual(found('Text { text: "Night light" }'), ["Night light"]);
  assert.deepEqual(found('title: open ? "connected" : ""'), ["connected"]);
  assert.deepEqual(found('return "Turn on " + name;'), ["Turn on "]);
});

test("wrapped text passes, disambiguation included", () => {
  assert.deepEqual(found('text: qsTr("Night light")'), []);
  assert.deepEqual(found('text: qsTr("Open", "a network with no password")'), []);
  assert.deepEqual(found('const UNNAMED = QT_TR_NOOP("A device");'), []);
  assert.deepEqual(found('qsTranslate("Context", "Some text")'), []);
});

test("names, ids, compared values and marked lines are not text", () => {
  const source = [
    'import "parts/My File.js" as Parts',
    'source: "NativeTranslator.qml"',
    'view: "network"',
    'visible: state === "connected"',
    'label: "Super+L" // i18n: not text',
  ].join("\n");
  assert.deepEqual(found(source), []);
});

test("returned, assigned, toasted and continued lowercase words are text", () => {
  assert.deepEqual(found('return "connected";'), ["connected"]);
  assert.deepEqual(found('view.toast("saved");'), ["saved"]);
  assert.deepEqual(found('root.error = "failed";'), ["failed"]);
  assert.deepEqual(found('sub: on\n    ? "running"\n    : "stopped"'), ["running", "stopped"]);
});

test("a unit glued to a value is text", () => {
  assert.deepEqual(found('text: n + " h"'), [" h"]);
});

test("a marker alone on its line covers the line below, and no further", () => {
  assert.deepEqual(found('// i18n: not text\ntext: "NixOS"\ntitle: "Night light"'), ["Night light"]);
  assert.deepEqual(found('run() // i18n: not text\ntext: "Night light"'), ["Night light"]);
});

test("the marker counts only at the end of its line", () => {
  assert.deepEqual(found('text: "Night light" // i18n: not textual'), ["Night light"]);
});

test("ids compared, matched or passed around are not text", () => {
  assert.deepEqual(found('if (kind === "network")\n    open("network");'), []);
  assert.deepEqual(found('return key === "row" ? 1 : 0;'), []);
});

test("line and block comments hold no literals, a // inside a string is not one", () => {
  const source = [
    '// the "Old name" row',
    'x: 1 // then "Another one"',
    '/* a "Block comment"',
    '   over "two lines" */',
    'url: "https://example.org/a" + "Kept text"',
  ].join("\n");
  assert.deepEqual(
    literals(source).map((literal) => literal.value),
    ["https://example.org/a", "Kept text"],
  );
});
