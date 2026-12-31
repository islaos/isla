// The status line's text: sync state, an account problem with its fix, syncing or signed out.
.pragma library
.import "../../core/dates.js" as Dates
.import "../kit/glyphs.js" as G

// { glyph, text, warn?, faint?, spin?, fix?, account?, after? } for `store` (CalendarStore), its connected `accounts`, those not ok (`bad`) and the minutes since the sync (`ago`).
function line(store, accounts, bad, ago) {
    const s = store.status;
    const n = accounts.length;
    if (s === "signedOut") return { glyph: G.alert, text: qsTrId("calendar.statusLine.noAccounts"), faint: true };
    if (s === "offline")
        return {
            glyph: G.wifiOff,
            text: qsTrId("calendar.statusLine.offlineShowingEventsSyncedAt").arg(
                store.offlineSince ? Dates.hm(store.offlineSince) : "--:--"
            ),
            warn: true,
        };
    if (s === "loading" || store.refreshing)
        return { glyph: G.sync, text: qsTrId("calendar.statusLine.syncingNAccountS", n), spin: true };
    if (bad.length) return problem(bad[0], ago);
    const text =
        ago === 0
            ? qsTrId("calendar.statusLine.syncedJustNowNAccount", n)
            : qsTrId("calendar.statusLine.syncedMinAgoNAccount", n).arg(ago);
    return { glyph: G.checkCircleOutline, text };
}

function problem(a, ago) {
    const texts = {
        reauth: qsTrId("calendar.statusLine.needsToSignInAgain").arg(a.label),
        blocked: qsTrId("calendar.statusLine.blockedByTheAdministrator").arg(a.label),
        ics: qsTrId("calendar.statusLine.readOnlyIcs").arg(a.label),
    };
    return {
        glyph: a.state === "ics" ? G.rss : G.accountAlert,
        text: texts[a.state] || a.label + ": " + (a.reason || a.state),
        warn: a.state !== "ics",
        fix:
            a.state === "reauth"
                ? qsTrId("calendar.statusLine.signIn")
                : a.state === "blocked"
                  ? qsTrId("calendar.statusLine.seeOptions")
                  : "",
        account: a,
        after: qsTrId("calendar.statusLine.syncedMinAgo").arg(ago),
    };
}
