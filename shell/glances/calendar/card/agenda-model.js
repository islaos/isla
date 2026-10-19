// The Agenda card's data (port of the mock's clusters, fold and paint): the flat list of sections, folds, now line, rows, peeks and brackets, plus the header line.
.pragma library

.import "../widgets/fmt.js" as Fmt

const MINUTE = 60000;
const TODAY_LIMIT = 5;
const TOMORROW_LIMIT = 3;
const SOON_MIN = 10; // Join sits on the row from T-10
const COUNT_MIN = 60; // rows say "in N min" inside the hour

function ms(d) {
    return d.getTime();
}

// The rows' events: long ones (8 h or more) are chips with the all-day ones.
function timed(list) {
    return (list || []).filter(e => !e.allDay && !e.long);
}

// My RSVP as the card shows it: an answer given in this card wins.
function responseOf(e, answers) {
    return answers[e.id] || e.response || "";
}

function isInvite(e, answers) {
    return !answers[e.id] && (!!e.invite || e.response === "needsAction");
}

// Two events overlap (any account) unless one is a focus block, declined or all day.
function overlaps(a, b, answers) {
    if (a.id === b.id || a.allDay || b.allDay || a.focus || b.focus)
        return false;
    if (responseOf(a, answers) === "declined" || responseOf(b, answers) === "declined")
        return false;
    if (a.overlaps && a.overlaps.indexOf(b.id) >= 0)
        return true;
    return ms(a.start) < ms(b.end) && ms(b.start) < ms(a.end);
}

// Consecutive events that overlap one already in the cluster: [[a], [b, c], [d]].
function clusters(list, answers) {
    const out = [];
    for (const e of list) {
        const g = out[out.length - 1];
        if (g && g.some(x => overlaps(x, e, answers)))
            g.push(e);
        else
            out.push([e]);
    }
    return out;
}

// The first `limit` events, never splitting a cluster: a pair across the fold stays whole.
function fold(groups, limit, all) {
    if (all)
        return { shown: groups, hidden: 0 };
    const shown = [];
    let n = 0;
    for (const g of groups) {
        if (n >= limit)
            break;
        shown.push(g);
        n += g.length;
    }
    const total = groups.reduce((s, g) => s + g.length, 0);
    return { shown: shown, hidden: total - n };
}

// The bracket piece an item of cluster `g` draws: the first bar's top to the last bar's bottom.
function bracketOf(i, g) {
    if (g.length < 2)
        return "";
    return i === 0 ? "first" : i === g.length - 1 ? "last" : "mid";
}

function rowItem(e, i, g, c) {
    const now = c.now, s = ms(e.start), end = ms(e.end);
    const past = end <= now, ongoing = s <= now && now < end;
    const pair = g.length > 1;
    return {
        kind: "row",
        event: e,
        past: past,
        rel: ongoing ? "now" : !past && s - now <= COUNT_MIN * MINUTE ? Fmt.rel(s - now) : "",
        soon: Fmt.soon(e, now, SOON_MIN),
        invite: isInvite(e, c.answers),
        declined: responseOf(e, c.answers) === "declined",
        pairHead: pair && i === 0,
        cross: pair && new Set(g.map(x => x.accountId)).size > 1,
        open: c.open === e.id,
        bracket: bracketOf(i, g)
    };
}

function peekItem(e, i, g, c) {
    return {
        kind: "peek",
        event: e,
        soon: Fmt.soon(e, c.now, SOON_MIN),
        invite: isInvite(e, c.answers),
        asked: !!c.answers[e.id],
        response: responseOf(e, c.answers),
        conflicts: c.all.filter(x => overlaps(e, x, c.answers)).slice(0, 2),
        bracket: g.length > 1 && i < g.length - 1 ? "mid" : ""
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

function note(text) {
    return { kind: "note", text: text };
}

// Today: ended events folded, the now line after what started, up to 5 to come.
function pushToday(out, today, c, p) {
    const ended = today.filter(e => ms(e.end) <= c.now);
    const ahead = today.filter(e => ms(e.end) > c.now);
    const n = today.length;
    out.items.push(section("Today", n + (n === 1 ? " event" : " events")));
    if (ended.length && !p.pastOpen)
        out.items.push(more(ended.length + " earlier", "past"));
    if (p.pastOpen)
        pushGroups(out, clusters(ended, c.answers), c);
    const f = fold(clusters(ahead, c.answers), TODAY_LIMIT, p.laterOpen);
    const first = f.shown.findIndex(g => ms(g[0].start) > c.now);
    const before = first < 0 ? f.shown : f.shown.slice(0, first);
    if (ended.length || before.length) {
        pushGroups(out, before, c);
        out.items.push({ kind: "now" });
    }
    pushGroups(out, first < 0 ? [] : f.shown.slice(first), c);
    if (!f.shown.length)
        out.items.push(note("Nothing else today"));
    if (f.hidden > 0)
        out.items.push(more("+" + f.hidden + " later", "later"));
}

// Tomorrow: up to 3, the same cluster rule.
function pushTomorrow(out, tomorrow, c, p) {
    const d = new Date(c.now);
    d.setDate(d.getDate() + 1);
    out.items.push(section("Tomorrow", Fmt.weekday(d)));
    if (!tomorrow.length) {
        out.items.push(note("Nothing scheduled"));
        return;
    }
    const f = fold(clusters(tomorrow, c.answers), TOMORROW_LIMIT, p.tomorrowOpen);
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
    const today = timed(p.today), tomorrow = timed(p.tomorrow);
    const c = { now: p.now, open: p.open, answers: p.answers, all: today.concat(tomorrow) };
    pushToday(out, today, c, p);
    pushTomorrow(out, tomorrow, c, p);
    return out;
}

// What the list shows changes only with this key: countdown minutes, the past/now boundary, answers.
function signature(p) {
    const today = timed(p.today);
    const ended = today.filter(e => ms(e.end) <= p.now).length;
    const ahead = today.filter(e => ms(e.end) > p.now).map(e => {
        const s = ms(e.start) - p.now;
        return (s <= 0 ? "n" : s <= COUNT_MIN * MINUTE ? Math.round(s / MINUTE) : "") + responseOf(e, p.answers);
    });
    return [p.loading, p.open, p.pastOpen, p.laterOpen, p.tomorrowOpen, ended, ahead.join(","), ms(Fmt.dayOf(p.now))].join("|");
}

// The header's line: "8 ahead · free after 8 PM".
function headline(list, now, loading, answers) {
    if (loading)
        return "Syncing…";
    const today = timed(list);
    const live = today.filter(e => ms(e.end) > now && responseOf(e, answers) !== "declined");
    if (live.length) {
        const free = new Date(Math.max.apply(null, live.map(e => ms(e.end))));
        return live.length + " ahead · free after " + Fmt.hmShort(free);
    }
    return today.length ? "Free the rest of the day" : "Nothing scheduled today";
}

function find(today, tomorrow, id) {
    return (today || []).concat(tomorrow || []).find(e => e.id === id) || null;
}

// The next meeting with a link that has not ended and is not declined (J).
function nextMeet(today, tomorrow, now, answers) {
    return timed(today).concat(timed(tomorrow)).find(e => ms(e.end) > now && responseOf(e, answers) !== "declined" && Fmt.isMeet(e)) || null;
}

// Tomorrow's first timed event I have not declined (the empty day's row).
function firstLive(list) {
    return timed(list).find(e => e.response !== "declined") || null;
}

// The address of an account, from one of its events (the reauth strip).
function accountEmail(today, tomorrow, accountId) {
    const e = (today || []).concat(tomorrow || []).find(x => x.accountId === accountId && x.account);
    return e ? e.account : "";
}
