// The Agenda card's data (port of the mock's clusters, fold and paint): the flat list of sections, folds, now line, rows, peeks and brackets, plus the header line.
.pragma library

.import "../../widgets/fmt.js" as Fmt
.import "agenda-events.js" as Ev

const MINUTE = 60000;
const TODAY_LIMIT = 5;
const TOMORROW_LIMIT = 3;
const SOON_MIN = 10; // Join sits on the row from T-10
const COUNT_MIN = 60; // rows say "in N min" inside the hour

function rowItem(e, i, g, c) {
    const now = c.now, s = Ev.ms(e.start), end = Ev.ms(e.end);
    const past = end <= now, ongoing = s <= now && now < end;
    const pair = g.length > 1;
    return {
        kind: "row",
        event: e,
        past: past,
        rel: ongoing ? "now" : !past && s - now <= COUNT_MIN * MINUTE ? Fmt.rel(s - now) : "",
        soon: Fmt.soon(e, now, SOON_MIN),
        invite: Ev.isInvite(e, c.answers),
        declined: Ev.responseOf(e, c.answers) === "declined",
        pairHead: pair && i === 0,
        cross: pair && new Set(g.map(x => x.accountId)).size > 1,
        open: c.open === e.id,
        bracket: Ev.bracketOf(i, g)
    };
}

function conflictsOf(e, c) {
    return c.all.filter(x => Ev.overlaps(e, x, c.answers)).slice(0, 2);
}

// The peek continues its row's bracket unless it is the cluster's last.
function peekBracket(i, g) {
    return g.length > 1 && i < g.length - 1 ? "mid" : "";
}

function peekItem(e, i, g, c) {
    return {
        kind: "peek",
        event: e,
        soon: Fmt.soon(e, c.now, SOON_MIN),
        invite: Ev.isInvite(e, c.answers),
        asked: !!c.answers[e.id],
        response: Ev.responseOf(e, c.answers),
        conflicts: conflictsOf(e, c),
        bracket: peekBracket(i, g)
    };
}

// The rows of some clusters; an open row is followed by its peek.
function pushGroups(out, groups, c) {
    for (const g of groups) {
        g.forEach((e, i) => {
            out.items.push(rowItem(e, i, g, c));
            out.order.push(e.id);
            if (c.open === e.id)
                out.items.push(peekItem(e, i, g, c));
        });
    }
}

function section(title, note) {
    return { kind: "section", title: title, note: note };
}

function more(text, which) {
    return { kind: "more", text: text, which: which };
}

// Today: ended events folded, the now line after what started, up to 5 to come.
function pushToday(out, today, c, p) {
    const ended = today.filter(e => Ev.ms(e.end) <= c.now);
    const ahead = today.filter(e => Ev.ms(e.end) > c.now);
    const n = today.length;
    out.items.push(section("Today", n + (n === 1 ? " event" : " events")));
    if (ended.length && !p.pastOpen)
        out.items.push(more(ended.length + " earlier", "past"));
    if (p.pastOpen)
        pushGroups(out, Ev.clusters(ended, c.answers), c);
    pushAhead(out, ahead, ended.length > 0, c, p);
}

// What is still to come today: the fold, the now line after what started, a note and the "+N later" line.
function pushAhead(out, ahead, hadEnded, c, p) {
    const f = Ev.fold(Ev.clusters(ahead, c.answers), TODAY_LIMIT, p.laterOpen);
    const first = f.shown.findIndex(g => Ev.ms(g[0].start) > c.now);
    const before = first < 0 ? f.shown : f.shown.slice(0, first);
    if (hadEnded || before.length) {
        pushGroups(out, before, c);
        out.items.push({ kind: "now" });
    }
    pushGroups(out, first < 0 ? [] : f.shown.slice(first), c);
    if (!f.shown.length)
        out.items.push({ kind: "note", text: "Nothing else today" });
    if (f.hidden > 0)
        out.items.push(more("+" + f.hidden + " later", "later"));
}

// Tomorrow: up to 3, the same cluster rule.
function pushTomorrow(out, tomorrow, c, p) {
    const d = new Date(c.now);
    d.setDate(d.getDate() + 1);
    out.items.push(section("Tomorrow", Fmt.weekday(d)));
    if (!tomorrow.length) {
        out.items.push({ kind: "note", text: "Nothing scheduled" });
        return;
    }
    const f = Ev.fold(Ev.clusters(tomorrow, c.answers), TOMORROW_LIMIT, p.tomorrowOpen);
    pushGroups(out, f.shown, c);
    if (f.hidden > 0)
        out.items.push(more("+" + f.hidden + " tomorrow", "tomorrow"));
}

// p: { today, tomorrow, now, loading, open, pastOpen, laterOpen, tomorrowOpen, answers }.
// Returns { items, order }: the list's items and the row ids in order (for the keys).
function build(p) {
    const out = { items: [], order: [] };
    if (p.loading) {
        out.items.push(section("Today", "loading"), { kind: "skeleton" });
        return out;
    }
    const today = Ev.timed(p.today), tomorrow = Ev.timed(p.tomorrow);
    const c = { now: p.now, open: p.open, answers: p.answers, all: today.concat(tomorrow) };
    pushToday(out, today, c, p);
    pushTomorrow(out, tomorrow, c, p);
    return out;
}

// What the list shows changes only with this key: countdown minutes, the past/now boundary, answers.
function signature(p) {
    const today = Ev.timed(p.today);
    const ended = today.filter(e => Ev.ms(e.end) <= p.now).length;
    const ahead = today.filter(e => Ev.ms(e.end) > p.now).map(e => {
        const s = Ev.ms(e.start) - p.now;
        return (s <= 0 ? "n" : s <= COUNT_MIN * MINUTE ? Math.round(s / MINUTE) : "") + Ev.responseOf(e, p.answers);
    });
    return [p.loading, p.open, p.pastOpen, p.laterOpen, p.tomorrowOpen, ended, ahead.join(","), Ev.ms(Fmt.dayOf(p.now))].join("|");
}
