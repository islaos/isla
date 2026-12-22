// The placeholder gate: what a translation must keep from its source.
import assert from "node:assert/strict";
import { test } from "node:test";
import { catalogProblems } from "../placeholders.mjs";

const message = (source, translation) =>
    `<message><source>${source}</source><translation>${translation}</translation></message>`;
const plural = (source, ...forms) =>
    `<message numerus="yes"><source>${source}</source><translation>${
        forms.map(form => `<numerusform>${form}</numerusform>`).join("")}</translation></message>`;

test("the same placeholders in any order pass", () => {
    assert.deepEqual(catalogProblems(message("%1 by %2", "%2: %1")), []);
    assert.deepEqual(catalogProblems(message("Used %1% on %2", "Usou %1% em %2")), []);
});

test("a dropped or invented placeholder fails", () => {
    assert.equal(catalogProblems(message("%1 by %2", "%1")).length, 1);
    assert.equal(catalogProblems(message("Volume", "Volume %1")).length, 1);
});

test("an untranslated message falls back to English", () => {
    assert.deepEqual(catalogProblems('<message><source>%1</source><translation type="unfinished"></translation></message>'), []);
});

test("a plural form may spell the number out but keeps the rest", () => {
    assert.deepEqual(catalogProblems(plural("%1 and %n more", "%1 and one more", "%1 and %n more")), []);
    assert.equal(catalogProblems(plural("%1 and %n more", "%n more", "%1 and %n more")).length, 1);
    assert.equal(catalogProblems(plural("%n monitor(s)", "%n monitor", "")).length, 1);
});

test("English must write every plural", () => {
    const empty = plural("%n monitor(s)", "", "");
    assert.deepEqual(catalogProblems(empty), []);
    assert.equal(catalogProblems(empty, { needsPlurals: true }).length, 1);
});
