// The Agenda card's event helpers: RSVP state, overlap clusters, the fold, and lookups by id, link or account.
.pragma library

.import "../../widgets/fmt.js" as Fmt

function ms(d) {
    return d.getTime();
}

// The rows' events: long ones (8 h or more) are chips with the all-day ones.
function timed(list) {
    return (list || []).filter((e) => !e.allDay && !e.long);
}

// My RSVP as the card shows it: an answer given in this card wins.
function responseOf(e, answers) {
    return answers[e.id] || e.response || "";
}

function isInvite(e, answers) {
    return !answers[e.id] && (!!e.invite || e.response === "needsAction");
}

function excluded(a, b, answers) {
    if (a.id === b.id || a.allDay || b.allDay || a.focus || b.focus) return true;
    return responseOf(a, answers) === "declined" || responseOf(b, answers) === "declined";
}

// Two events overlap (any account) unless one is a focus block, declined or all day.
function overlaps(a, b, answers) {
    if (excluded(a, b, answers)) return false;
    if (a.overlaps && a.overlaps.indexOf(b.id) >= 0) return true;
    return ms(a.start) < ms(b.end) && ms(b.start) < ms(a.end);
}

// Consecutive events that overlap one already in the cluster: [[a], [b, c], [d]].
function clusters(list, answers) {
    const out = [];
    for (const e of list) {
        const g = out[out.length - 1];
        if (g && g.some((x) => overlaps(x, e, answers))) g.push(e);
        else out.push([e]);
    }
    return out;
}

// The first `limit` events, never splitting a cluster: a pair across the fold stays whole.
function fold(groups, limit, all) {
    if (all) return { shown: groups, hidden: 0 };
    const shown = [];
    let n = 0;
    for (const g of groups) {
        if (n >= limit) break;
        shown.push(g);
        n += g.length;
    }
    const total = groups.reduce((s, g) => s + g.length, 0);
    return { shown: shown, hidden: total - n };
}

// The bracket piece an item of cluster `g` draws: the first bar's top to the last bar's bottom.
function bracketOf(i, g) {
    if (g.length < 2) return "";
    return i === 0 ? "first" : i === g.length - 1 ? "last" : "mid"; // i18n: not text
}

function find(today, tomorrow, id) {
    return (today || []).concat(tomorrow || []).find((e) => e.id === id) || null;
}

// The next meeting with a link that has not ended and is not declined (J).
function nextMeet(today, tomorrow, now, answers) {
    return (
        timed(today)
            .concat(timed(tomorrow))
            .find((e) => ms(e.end) > now && responseOf(e, answers) !== "declined" && Fmt.isMeet(e)) || null
    );
}

// Tomorrow's first timed event I have not declined (the empty day's row).
function firstLive(list) {
    return timed(list).find((e) => e.response !== "declined") || null;
}

// The address of an account, from one of its events (the reauth strip).
function accountEmail(today, tomorrow, accountId) {
    const e = (today || []).concat(tomorrow || []).find((x) => x.accountId === accountId && x.account);
    return e ? e.account : "";
}

// The header's line: "8 ahead · free after 8 PM".
function headline(list, now, loading, answers) {
    if (loading) return qsTrId("glances.agendaEvents.syncing");
    const today = timed(list);
    const live = today.filter((e) => ms(e.end) > now && responseOf(e, answers) !== "declined");
    if (live.length) {
        const free = new Date(
            Math.max.apply(
                null,
                live.map((e) => ms(e.end))
            )
        );
        return qsTrId("glances.agendaEvents.nAheadFreeAfter", live.length).arg(Fmt.hmShort(free));
    }
    return today.length
        ? qsTrId("glances.agendaEvents.freeTheRestOfThe")
        : qsTrId("glances.agendaEvents.nothingScheduledToday");
}
