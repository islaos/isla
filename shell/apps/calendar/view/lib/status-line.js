// The status line's text: sync state, an account problem with its fix, syncing or signed out.
.pragma library
.import "../../core/dates.js" as Dates
.import "../kit/glyphs.js" as G

// { glyph, text, warn?, faint?, spin?, fix?, account?, after? } for `store` (CalendarStore), its connected `accounts`, those not ok (`bad`) and the minutes since the sync (`ago`).
function line(store, accounts, bad, ago) {
    const s = store.status;
    const n = accounts.length;
    if (s === "signedOut") return { glyph: G.alert, text: qsTr("No accounts"), faint: true };
    if (s === "offline")
        return {
            glyph: G.wifiOff,
            text: qsTr("Offline. Showing events synced at %1").arg(
                store.offlineSince ? Dates.hm(store.offlineSince) : "--:--"
            ),
            warn: true,
        };
    if (s === "loading" || store.refreshing)
        return { glyph: G.sync, text: qsTr("Syncing %n account(s)", "", n), spin: true };
    if (bad.length) return problem(bad[0], ago);
    const text =
        ago === 0
            ? qsTr("Synced just now, %n account(s)", "", n)
            : qsTr("Synced %1 min ago, %n account(s)", "", n).arg(ago);
    return { glyph: G.checkCircleOutline, text };
}

function problem(a, ago) {
    const texts = {
        reauth: qsTr("%1 needs to sign in again").arg(a.label),
        blocked: qsTr("%1 blocked by the administrator").arg(a.label),
        ics: qsTr("%1 read only (ICS)").arg(a.label),
    };
    return {
        glyph: a.state === "ics" ? G.rss : G.accountAlert,
        text: texts[a.state] || a.label + ": " + (a.reason || a.state),
        warn: a.state !== "ics",
        fix: a.state === "reauth" ? qsTr("Sign in") : a.state === "blocked" ? qsTr("See options") : "",
        account: a,
        after: qsTr("· synced %1 min ago").arg(ago),
    };
}
