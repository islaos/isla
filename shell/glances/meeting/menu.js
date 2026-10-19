// The meeting glance's quick actions (calendar-final SPEC 6.2, mock menuOf): the head and the rows for each live phase.
.pragma library
.import "../calendar/widgets/fmt.js" as Fmt

// `m` is LiveMeeting, `cal` the Calendar provider, `g` CalGlyph.
function head(m, g) {
    const e = m.event;
    if (!e)
        return { glyph: g.videoOutline, text: "Meeting" };
    const nick = Fmt.nick(e.title);
    if (m.phase === "call")
        return { glyph: g.videoOutline, text: "In call: ", bold: nick, tail: " · " + Fmt.clock(m.elapsedMs) };
    if (m.phase === "ended")
        return { glyph: g.videoOutline, text: "Ended: ", bold: nick };
    const lead = m.lead;
    const when = lead > 0 ? "in " + Fmt.clock(lead) : "started " + Fmt.rel(lead);
    return { glyph: g.videoOutline, text: "", bold: nick, tail: " · " + Fmt.hm(e.start) + " · " + when };
}

function copy(cal, g, e) {
    return { label: "Copy link", glyph: g.copy, hint: Fmt.meetAddress(e), run: () => cal.copyLink(e.id) };
}

function browser(cal, g, e) {
    return { label: "Open in browser", glyph: g.openInNew, hint: "Google Calendar", run: () => cal.openInBrowser(e.id) };
}

// In a call: the switch (when planned), the link, the browser, leaving.
function callRows(m, cal, g, e) {
    const rows = [];
    const plan = m.meeting ? m.meeting.switchTo : null;
    const nx = plan ? plan.event : null;
    if (nx)
        rows.push({ label: "Switch to " + Fmt.nick(nx.title), glyph: g.swap, hint: Fmt.hm(nx.start), on: true, run: () => cal.switchTo(nx.id) });
    rows.push(copy(cal, g, e), browser(cal, g, e));
    rows.push({ label: "Leave call", glyph: g.phoneHangup, run: () => cal.leave(e.id) });
    return rows;
}

// Before the call: Join, the link, Snooze 5 min, Decline… (the waiting
// room in its decline mode), Dismiss (the island lets it go, no reply),
// the browser.
function waitRows(m, cal, g, e) {
    return [
        { label: "Join", glyph: g.video, hint: "Super+Alt+J", on: true, run: () => cal.join(e.id) },
        copy(cal, g, e),
        { label: "Snooze 5 min", glyph: g.alarmSnooze, hint: "until " + Fmt.hm(new Date(m.now + 5 * 60000)), run: () => cal.snooze(e.id, 5) },
        {
            label: "Decline…", glyph: g.closeCircle, hint: "optional note", run: (deck, entry) => {
                m.startDecline(e.id);
                deck.open(entry);
            }
        },
        { label: "Dismiss", glyph: g.close, hint: "no reply sent", run: () => cal.dismiss(e.id) },
        browser(cal, g, e)
    ];
}

// [{ label, glyph, hint, on, run(deck, entry) }].
function rows(m, cal, g) {
    const e = m.event;
    if (!e)
        return [];
    if (m.phase === "conflict")
        return [
            { label: "Choose", glyph: g.swap, on: true, run: (deck, entry) => deck.open(entry) },
            { label: "Decide later", glyph: g.clockOutline, run: () => cal.choose("later") }
        ];
    if (m.phase === "call")
        return callRows(m, cal, g, e);
    if (m.phase === "ended")
        return [copy(cal, g, e), browser(cal, g, e)];
    return waitRows(m, cal, g, e);
}
