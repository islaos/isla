// The quick add parser's shared tools: cutting a match out of the sentence, 12 h clocks and ordered rule lists.
.pragma library
.import "../../../core/dates.js" as Dates

// Cuts the first match of `re` that `accept` (optional) takes out of the sentence box `s`.
function take(s, re, accept) {
    const g = new RegExp(re.source, re.flags + "g");
    for (let m = g.exec(s.text); m; m = g.exec(s.text)) {
        if (accept && !accept(m)) {
            g.lastIndex = m.index + 1;
            continue;
        }
        s.text = s.text.slice(0, m.index) + " " + s.text.slice(m.index + m[0].length);
        return m;
    }
    return null;
}

// 12 h clock: "9pm" is 21, "12am" is 0.
function hour(h, ampm) {
    const a = (ampm || "").toLowerCase();
    if (a === "pm" && h < 12) return h + 12;
    if (a === "am" && h === 12) return 0;
    return h;
}

// Runs `rules` ({ re, accept?(m, ctx), make(m, ctx) }) in order: the first
// one that matches is cut out of the sentence and its `make` answers.
function first(s, rules, ctx) {
    for (const r of rules) {
        const m = take(s, r.re, r.accept ? (x) => r.accept(x, ctx) : null);
        if (m) return r.make(m, ctx);
    }
    return null;
}

function minutes(h, m, ampm) {
    return hour(+h, ampm) * 60 + +(m || 0);
}

// "#personal" -> Personal, "#family" -> Family, "#team" -> Reservations team (writable `calendars`).
function calendarOf(tag, calendars) {
    const t = Dates.fold(tag);
    if (t.length < 3) return null;
    return (
        calendars.find((c) => Dates.fold(c.name).startsWith(t)) ||
        calendars.find((c) =>
            Dates.fold(c.name)
                .split(" ")
                .some((w) => w.startsWith(t))
        ) ||
        null
    );
}
