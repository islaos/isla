// The shell's JS sentences with untrusted names in them: one pass, so a name cannot take a placeholder.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

// A .pragma library file as a function of the imports it names.
function load(path, scope, names) {
    const source = readFileSync(new URL(`../../../shell/${path}`, import.meta.url), "utf8");
    const body = source.replace(/^\.(pragma|import).*$/gm, "");
    const all = { qsTr: text => text, QT_TR_NOOP: text => text, ...scope };
    return new Function(...Object.keys(all), `${body}\nreturn { ${names.join(", ")} };`)(...Object.values(all));
}

const Sentence = load("services/i18n/fill.js", {}, ["fill"]);

test("a value holding a placeholder stays itself, and a spare value is ignored", () => {
    assert.equal(Sentence.fill("%2 and %1", ["Buds %2", "Speaker"]), "Speaker and Buds %2");
    assert.equal(Sentence.fill("%1, off", ["NordVPN", "Brazil"]), "NordVPN, off");
});

test("two device names keep their places", () => {
    const Table = { space: "20", drop: "0-8", mark: "300-36f" };
    const { list } = load("services/text/names.js", { Sentence, Table }, ["list", "safe"]);
    assert.equal(list(["Buds %2", "Speaker"], "?").replace(/[\u2068\u2069]/g, ""), "Buds %2 and Speaker");
});

test("an app holding the power mode cannot take the game's place", () => {
    const { heldHint } = load("services/power/power.js", { Sentence }, ["heldHint"]);
    assert.equal(heldHint("Balanced", "App %3", "Steam"), "Held at Balanced by App %3 while Steam runs.");
});

test("isla-night's status stays English", () => {
    const { state } = load("services/display/night/status-line.js", {}, ["state"]);
    const light = { active: false, until: 0, nextOn: 1, schedule: "sun", untilText: "", nextText: "18:00" };
    assert.equal(state(light), "Turns on at sunset, 18:00");
    assert.equal(state({ ...light, active: true, until: 1, untilText: "06:12" }), "On until 06:12");
});
