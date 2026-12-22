// The launcher finds recorder results by their English titles, in origin's order, and the clipboard ignores accents.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

function load(path, names, scope = {}) {
    const source = readFileSync(new URL(`../../../shell/${path}`, import.meta.url), "utf8");
    const body = source.replace(/^\.(pragma|import).*$/gm, "");
    return new Function(...Object.keys(scope), `${body}\nreturn { ${names} };`)(...Object.values(scope));
}

const Registry = load("services/guide/features.js", "fold", { QT_TR_NOOP: text => text, List: { build: () => [] } });
const { rank } = load("services/desktop/rank.js", "rank", { Registry });
const { STOP, english } = load("launcher/system/recorder.js", "STOP, english");

test("Stop recording is found by its English title", () => {
    const source = readFileSync(new URL("../../../shell/launcher/system/RecorderResults.qml", import.meta.url), "utf8");
    assert.match(source, /english: Names\.STOP,/);
    assert.equal(rank(STOP, "stop recording"), 1000);
});

test("the plain recording ranks ahead of its audio variants", () => {
    const name = "Record the monitor";
    const q = Registry.fold(name);
    const scores = ["none", "mic", "system", "both"].map(a => rank(english(name, a), q));
    assert.equal(rank(name, q), 1000);
    assert.deepEqual(scores, [900 - 32, 900 - 38, 900 - 36, 900 - 55]);
});

test("the clipboard search ignores accents, typed or not", () => {
    const { matches } = load("services/clipboard/clip.js", "matches", { Registry, qsTr: text => text });
    const item = { kind: "text", title: "Reunião amanhã" };
    assert.equal(matches(item, "reuniao amanha"), true);
    assert.equal(matches({ kind: "text", title: "Reuniao" }, "reunião"), true);
    assert.equal(matches(item, "ontem"), false);
});
