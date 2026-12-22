// The glances' translated searches and library words: the country picker, the VPN fallbacks and the Agenda's data-only lines.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

function load(path, names, scope = {}) {
    const source = readFileSync(new URL(`../../../shell/${path}`, import.meta.url), "utf8");
    const body = source.replace(/^\.(pragma|import).*$/gm, "");
    return new Function(...Object.keys(scope), `${body}\nreturn { ${names} };`)(...Object.values(scope));
}

const Registry = load("services/guide/features.js", "fold", { QT_TR_NOOP: text => text, List: { build: () => [] } });
const portuguese = text => ({ "Fastest server": "Servidor mais rápido", "The VPN command failed": "O comando da VPN falhou" })[text] ?? text;
const countries = [{ id: "Peru", name: "Peru" }, { id: "Sao_Tome", name: "São Tomé" }];
const { rank } = load("glances/vpn/card/country-rank.js", "rank", { Registry, qsTr: portuguese });
const ids = query => rank(query, countries).map(c => c.id);

test("the fastest server is found in both languages, accents typed or not", () => {
    assert.deepEqual(ids("rapido"), [""]);
    assert.deepEqual(ids("Rápido"), [""]);
    assert.deepEqual(ids("fastest"), [""]);
    assert.deepEqual(ids("sao tome"), ["Sao_Tome"]);
});

test("only Isla's own VPN errors are reworded; the command's line stays", () => {
    const { failure } = load("glances/vpn/words.js", "failure", { qsTr: portuguese });
    assert.equal(failure("nordvpn-failed"), "O comando da VPN falhou");
    assert.equal(failure("Whoops! Try again."), "Whoops! Try again.");
});

test("a size pair drops the first unit only when both share it", () => {
    const Fill = load("services/i18n/fill.js", "fill");
    const Lang = load("services/i18n/locale.js", "decimal", { qsTr: () => "en", Qt: {} });
    const { sizeOf } = load("glances/system/format.js", "sizeOf", { Fill, Lang, qsTr: text => text });
    assert.equal(sizeOf(412 * 1024 ** 3, 931 * 1024 ** 3), "412 of 931 GB");
});

test("decimals take the interface's separator, and English keeps the dot", () => {
    const Qt = { locale: code => ({ decimalPoint: code === "pt_BR" ? "," : "." }) };
    for (const [code, rate, share] of [["en", "7.9 Mb/s", "0.8%"], ["pt_BR", "7,9 Mb/s", "0,8%"]]) {
        const Lang = load("services/i18n/locale.js", "decimal", { qsTr: () => code, Qt });
        const format = load("glances/system/format.js", "rate, share", { Fill: {}, Lang });
        assert.equal(format.rate(987500), rate);
        assert.equal(format.share(0.8), share);
    }
});

test("the Agenda's lines carry ids and counts, not words", () => {
    const Ev = { timed: list => list, ms: d => d.getTime() };
    const { build } = load("glances/calendar/card/session/agenda-model.js", "build", { Ev, Fmt: {} });
    assert.deepEqual(build({ loading: true }).items[0], { kind: "section", day: "today", count: -1, date: undefined });
});
