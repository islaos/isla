// Features search finds an entry by its English words and by the translated ones.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const words = { "Calendar": "Agenda", "events agenda schedule google": "eventos compromissos calendário" };

function registry() {
    const source = readFileSync(new URL("../../../shell/services/guide/features.js", import.meta.url), "utf8");
    const scope = {
        QT_TR_NOOP: text => text,
        qsTr: text => text,
        qsTranslate: (context, text) => words[text] ?? text,
        List: { build: () => [] },
    };
    const body = source.replace(/^\.(pragma|import).*$/gm, "");
    return new Function(...Object.keys(scope), `${body}\nreturn { matches, text };`)(...Object.values(scope));
}

const entry = { name: "Calendar", line: "Your meetings", words: "events agenda schedule google" };

test("a feature is found by its English name and by the translated one", () => {
    const { matches, text } = registry();
    assert.equal(matches(entry, "calendar meet"), true);
    assert.equal(matches(entry, "agenda compromissos"), true);
    assert.equal(matches(entry, "correio"), false);
    assert.equal(text(undefined), "");
});

test("accents do not count, typed or not", () => {
    const { matches } = registry();
    assert.equal(matches(entry, "calendario"), true);
    assert.equal(matches(entry, "Calendário"), true);
    assert.equal(matches(entry, "evéntos"), true);
});

// The hardcoded-text gate cannot tell this list's ids, keys and IPC calls from its text.
test("every feature's name, line, words and hint is marked for translation", () => {
    const source = readFileSync(new URL("../../../shell/services/guide/feature-list.js", import.meta.url), "utf8");
    const marked = text => new String(text);
    const build = new Function("QT_TR_NOOP", `${source.replace(/^\.pragma.*$/m, "")}\nreturn build;`)(marked);
    const entries = build((id, area, name, line, glyph, keys, ipc, words, added, extra) => ({ id, name, line, words, hint: extra?.hint }));
    assert.ok(entries.length > 80);
    for (const { id, name, line, words, hint } of entries) {
        for (const value of [name, line, words])
            assert.ok(value instanceof String, `${id}: "${value}" is not in QT_TR_NOOP`);
        // A one-character hint is a key to type, not a word.
        assert.ok(hint === undefined || hint.length === 1 || hint instanceof String, `${id}: hint "${hint}" is not in QT_TR_NOOP`);
    }
});
