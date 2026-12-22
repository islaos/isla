// Features search finds an entry by its English words and by the translated ones.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const words = { "Calendar": "Agenda", "events agenda schedule google": "eventos compromissos" };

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
