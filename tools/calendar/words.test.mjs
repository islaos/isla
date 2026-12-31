// The calendar's quick add and "Go to" parsers read Portuguese words in Portuguese, and English ones as before.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const qsTr = (text, _, n) => text.replace("%n", n);

function load(path, names, scope = {}) {
  const source = readFileSync(new URL(`../../shell/apps/calendar/${path}`, import.meta.url), "utf8");
  const body = source.replace(/^\.(pragma|import).*$/gm, "");
  const all = { qsTr, ...scope };
  return new Function(...Object.keys(all), `${body}\nreturn { ${names} };`)(...Object.values(all));
}

const locale = (code) => {
  const name = (options) => new Intl.DateTimeFormat(code, { ...options, timeZone: "UTC" });
  return {
    name: code.replace("-", "_"),
    firstDayOfWeek: 0,
    dayName: (i, form) => name({ weekday: form ? "short" : "long" }).format(Date.UTC(2023, 0, 1 + i)),
    monthName: (i, form) => name({ month: form ? "short" : "long" }).format(Date.UTC(2023, i, 1)),
    dateFormat: () => (code === "pt-BR" ? "dd/MM/yyyy" : "M/d/yyyy"),
  };
};

function parsers(code) {
  const chosen = locale(code);
  const Qt = { locale: (name) => (name ? locale("en-US") : chosen) };
  const Lang = { chosen: () => chosen };
  const Dates = load("core/dates.js", "loc, fold, dayStart, addDays, FIRST_DAY", {
    Lang,
    Qt,
  });
  const Calc = load("view/jump/jump-calc.js", "addDays, addMonths, valid, rel, inUnits, unitsAgo");
  const Pt = load("view/jump/jump-pt.js", "english");
  const Words = load("view/jump/jump-words.js", "typed, weekdayIndex, monthIndex, monthFirstLocale", { Dates, Pt, Qt });
  const Jump = load("view/jump/jump-parse.js", "parse", { Dates, Words, Calc });
  const Rules = load("compose/quick/parse/quick-rules.js", "take, hour, first, minutes, calendarOf", { Dates });
  const QuickPt = load("compose/quick/parse/quick-pt.js", "days, parse, TIMES", { Dates, Rules });
  const Day = load("compose/quick/parse/quick-day.js", "parseDay", { Dates, Rules, Pt: QuickPt });
  const Time = load("compose/quick/parse/quick-time.js", "parseLength, TIMES", { Rules });
  const Quick = load("compose/quick/parse/quick-parse.js", "parse, localeNames", {
    Dates,
    Rules,
    Day,
    Time,
    Pt: QuickPt,
    Qt,
  });
  return { jump: Jump.parse, quick: (text) => Quick.parse(text, now, [], Quick.localeNames(chosen)) };
}

// Wednesday.
const now = new Date(2026, 9, 7, 10, 0);
const day = (date) => `${date.getMonth() + 1}/${date.getDate()}`;

test("Go to reads Portuguese words", () => {
  const { jump } = parsers("pt-BR");
  const cases = {
    hoje: "10/7",
    amanhã: "10/8",
    "depois de amanhã": "10/9",
    "semana que vem": "10/11",
    "próximo mês": "11/1",
    "em 3 dias": "10/10",
    "há 2 dias": "10/5",
    "+2 semanas": "10/21",
    "próxima sexta-feira": "10/9",
    "15 de novembro": "11/15",
    "dia 20": "10/20",
    "20/11": "11/20",
    friday: "10/9",
    "nov 15": "11/15",
  };
  for (const [typed, expected] of Object.entries(cases)) assert.equal(day(jump(typed, now).date), expected, typed);
});

test("quick add reads Portuguese words and keeps the rest as the title", () => {
  const { quick } = parsers("pt-BR");
  const q = quick("Café com a Joana sexta às 9:30 por 30 min com meet");
  assert.deepEqual([q.title, day(q.day), q.start, q.min, q.meet], ["Café com a Joana", "10/9", [9, 30], 30, true]);
  const r = quick("Revisão amanhã das 14h às 15h30");
  assert.deepEqual([r.title, day(r.day), r.start, r.min], ["Revisão", "10/8", [14, 0], 90]);
  const s = quick("Folga dia inteiro 15 de novembro");
  assert.deepEqual([s.title, day(s.day), s.allDay], ["Folga", "11/15", true]);
  assert.equal(day(quick("Retro no dia 20 as 16h").day), "10/20");
  const t = quick("Turma de 30 a 40 alunos");
  assert.deepEqual([t.title, t.start], ["Turma de 30 a 40 alunos", null]);
});

test("Portuguese still reads the English day and month names", () => {
  const { quick } = parsers("pt-BR");
  assert.equal(day(quick("Coffee Friday 9:30").day), "10/9");
  assert.equal(day(quick("Launch Nov 15").day), "11/15");
  assert.equal(day(quick("Launch 15 de november").day), "11/15");
});

test("English parses as before and ignores Portuguese words", () => {
  const { jump, quick } = parsers("en-US");
  assert.equal(day(jump("next week", now).date), "10/11");
  assert.equal(jump("in 1 week", now).how, "in 1 week(s)");
  assert.equal(jump("amanha", now), null);
  const q = quick("Coffee with Joana Friday 9:30 for 30 min with meet");
  assert.deepEqual([q.title, day(q.day), q.start, q.min, q.meet], ["Coffee with Joana", "10/9", [9, 30], 30, true]);
  assert.equal(quick("Plano amanhã").day, null);
});
