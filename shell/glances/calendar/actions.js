// The Calendar glance's quick actions (calendar-final SPEC 5.1): the head and the rows built from the next event.
.pragma library
.import "widgets/fmt.js" as Fmt

const MIN = 60000;

// The first timed (not long), not declined event of today then tomorrow not ended at `now`.
function next(cal, now) {
    return (
        cal.today
            .concat(cal.tomorrow)
            .find((e) => !e.allDay && !e.long && e.response !== "declined" && e.end.getTime() > now) || null
    );
}

// `g` holds the glyph strings (CalGlyph), `cal` the Calendar provider.
function head(cal, g, now) {
    if (cal.status === "signedOut") return { glyph: g.calAccount, text: qsTr("No account connected") };
    const nx = next(cal, now);
    if (nx && nx.start.getTime() - now < 12 * 3600000) {
        const lead = nx.start.getTime() - now;
        return {
            glyph: g.calToday,
            text: (lead > 0 ? qsTr("Next:") : qsTr("Now:")) + " ",
            bold: Fmt.hm(nx.start),
            tail: " " + Fmt.short(nx.title) + (lead > 0 ? " · " + Fmt.rel(lead) : ""),
        };
    }
    return { glyph: g.calToday, text: "", bold: Fmt.dateShort(new Date(now)), tail: " · " + qsTr("nothing scheduled") };
}

function eventRows(cal, g, nx, now) {
    const rows = [];
    const lead = nx.start.getTime() - now;
    const meet = Fmt.isMeet(nx);
    if (meet) {
        rows.push({
            label: qsTr("Join: %1").arg(Fmt.short(nx.title)),
            glyph: g.video,
            hint: cal.joinKeys,
            on: true,
            run: () => cal.join(nx.id),
        });
        rows.push({ label: qsTr("Copy Meet link"), glyph: g.copy, run: () => cal.copyLink(nx.id) });
    }
    if (meet && lead > 0 && lead < 60 * MIN)
        rows.push({
            label: qsTr("Snooze reminder"),
            glyph: g.alarmSnooze,
            hint: Fmt.dur(5),
            run: () => cal.snooze(nx.id, 5),
        });
    if (nx.location && !meet)
        rows.push({
            label: qsTr("Open in Maps"),
            glyph: g.mapMarker,
            hint: nx.location.split(",")[0],
            run: () => cal.openMaps(nx.id),
        });
    rows.push({
        label: qsTr("Open in browser"),
        glyph: g.openInNew,
        hint: "Google Calendar", // i18n: not text
        run: () => cal.openInBrowser(nx.id),
    });
    return rows;
}

// [{ label, glyph, hint, on, run(deck, entry) }]; the deck adds the bubble row.
function rows(cal, g, now) {
    if (cal.status === "signedOut")
        return [
            {
                label: qsTr("Connect Google account"),
                glyph: g.accountPlus,
                on: true,
                run: (deck, entry) => deck.open(entry),
            },
        ];
    const nx = next(cal, now);
    const list = nx && nx.start.getTime() - now < 12 * 3600000 ? eventRows(cal, g, nx, now) : [];
    list.push({ label: qsTr("New event"), glyph: g.calPlus, hint: "N", run: () => cal.newEvent() });
    list.push({ label: qsTr("Open calendar"), glyph: g.calMonth, hint: cal.openKeys, run: () => cal.openApp() });
    return list;
}
