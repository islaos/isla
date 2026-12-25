// The meeting glance's quick actions (calendar-final SPEC 6.2, mock menuOf): the head and the rows for each live phase.
.pragma library
.import "../calendar/widgets/fmt.js" as Fmt
.import "../../services/i18n/fill.js" as Fill

// `m` is LiveMeeting, `cal` the Calendar provider, `g` CalGlyph.
function head(m, g) {
    const e = m.event;
    if (!e) return { glyph: g.videoOutline, text: qsTr("Meeting") };
    const nick = Fmt.nick(e.title);
    if (m.phase === "call")
        return { glyph: g.videoOutline, text: qsTr("In call: "), bold: nick, tail: " · " + Fmt.clock(m.elapsedMs) };
    if (m.phase === "ended") return { glyph: g.videoOutline, text: qsTr("Ended: "), bold: nick };
    const lead = m.lead;
    const when =
        lead > 0 ? Fill.fill(qsTr("in %1"), [Fmt.clock(lead)]) : Fill.fill(qsTr("started %1"), [Fmt.rel(lead)]);
    return { glyph: g.videoOutline, text: "", bold: nick, tail: " · " + Fmt.hm(e.start) + " · " + when };
}

function copy(cal, g, e) {
    return { label: qsTr("Copy link"), glyph: g.copy, hint: Fmt.meetAddress(e), run: () => cal.copyLink(e.id) };
}

function browser(cal, g, e) {
    const service = "Google Calendar"; // i18n: not text
    return { label: qsTr("Open in browser"), glyph: g.openInNew, hint: service, run: () => cal.openInBrowser(e.id) };
}

// In a call: the switch (when planned), the link, the browser, leaving.
function callRows(m, cal, g, e) {
    const rows = [];
    const plan = m.meeting ? m.meeting.switchTo : null;
    const nx = plan ? plan.event : null;
    if (nx)
        rows.push({
            label: Fill.fill(qsTr("Switch to %1"), [Fmt.nick(nx.title)]),
            glyph: g.swap,
            hint: Fmt.hm(nx.start),
            on: true,
            run: () => cal.switchTo(nx.id),
        });
    rows.push(copy(cal, g, e), browser(cal, g, e));
    rows.push({ label: qsTr("Leave call"), glyph: g.phoneHangup, run: () => cal.leave(e.id) });
    return rows;
}

// Before the call: Join, the link, Snooze 5 min, Decline… (the waiting
// room in its decline mode), Dismiss (the island lets it go, no reply),
// the browser.
function waitRows(m, cal, g, e) {
    return [
        { label: qsTr("Join"), glyph: g.video, hint: cal.joinKeys, on: true, run: () => cal.join(e.id) },
        copy(cal, g, e),
        {
            label: qsTr("Snooze 5 min"),
            glyph: g.alarmSnooze,
            hint: Fill.fill(qsTr("until %1"), [Fmt.hm(new Date(m.now + 5 * 60000))]),
            run: () => cal.snooze(e.id, 5),
        },
        {
            label: qsTr("Decline…"),
            glyph: g.closeCircle,
            hint: qsTr("optional note"),
            run: (deck, entry) => {
                m.startDecline(e.id);
                deck.open(entry);
            },
        },
        { label: qsTr("Dismiss"), glyph: g.close, hint: qsTr("no reply sent"), run: () => cal.dismiss(e.id) },
        browser(cal, g, e),
    ];
}

// [{ label, glyph, hint, on, run(deck, entry) }].
function rows(m, cal, g) {
    const e = m.event;
    if (!e) return [];
    if (m.phase === "conflict")
        return [
            { label: qsTr("Choose"), glyph: g.swap, on: true, run: (deck, entry) => deck.open(entry) },
            { label: qsTr("Decide later"), glyph: g.clockOutline, run: () => cal.choose("later") }, // i18n: not text
        ];
    if (m.phase === "call") return callRows(m, cal, g, e);
    if (m.phase === "ended") return [copy(cal, g, e), browser(cal, g, e)];
    return waitRows(m, cal, g, e);
}
