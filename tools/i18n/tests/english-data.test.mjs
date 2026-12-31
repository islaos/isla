// Texts that also work as data: a helper's English sentence finds its key, and the English a row keeps is never a key.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { qt } from "../texts.mjs";

function load(path, names, scope = {}) {
  const source = readFileSync(new URL(`../../../shell/${path}`, import.meta.url), "utf8");
  const body = source.replace(/^\.(pragma|import).*$/gm, "");
  const all = { ...qt("pt-BR"), ...scope };
  return new Function(...Object.keys(all), `${body}\nreturn { ${names} };`)(...Object.values(all));
}

const Fill = load("services/i18n/fill.js", "fill");

test("the palette service's and the sign-in helper's English reasons are translated, others pass", () => {
  const { problem } = load("appearance/lines.js", "problem", { Fill });
  assert.equal(problem("matugen gave no colors"), qt("pt-BR").qsTrId("appearance.lines.matugenGaveNoColors"));
  assert.equal(problem("disk full"), "disk full");
  const { shown } = load("apps/spotify/service/auth/helper-text.js", "shown");
  assert.notEqual(shown("Spotify sign-in was cancelled"), "Spotify sign-in was cancelled");
  assert.equal(shown("port 8888 in use"), "port 8888 in use");
});

test("a Spotify row keeps English and shows the language's words", () => {
  const Qt = { formatDate: (date, format) => format, locale: () => "" };
  const Lang = { chosen: () => ({ toString: (date, format) => `pt ${format}` }) };
  const Dates = load("apps/spotify/service/rows/dates.js", "short, weekday", { Qt, Lang });
  const Words = load("apps/spotify/service/rows/words.js", "set, of, phrase, kind, ALBUM, TODAY", {
    Fill,
    Lang,
    Qt,
    Dates,
  });
  const row = Words.set({}, "title", Words.phrase(Words.TODAY));
  assert.equal(row.title, "Today");
  assert.equal(Words.of(row, "title"), "Hoje");
  assert.equal(Words.kind("Album"), "Álbum");
  assert.equal(Dates.short("2026-10-02", false), "MMM d");
  assert.notEqual(Dates.short("2026-10-02", true), "spotify.dates.mmmD");
});
