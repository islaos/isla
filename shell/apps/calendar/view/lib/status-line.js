// The status line's text: sync state, an account problem with its fix, syncing or signed out.
.pragma library
.import "../../core/dates.js" as Dates
.import "../kit/glyphs.js" as G

// { glyph, text, warn?, faint?, spin?, fix?, account?, after? } for `store` (CalendarStore), its connected `accounts`, those not ok (`bad`) and the minutes since the sync (`ago`).
function line(store, accounts, bad, ago) {
    const s = store.status;
    const plural = accounts.length === 1 ? " account" : " accounts";
    if (s === "signedOut") return { glyph: G.alert, text: "No accounts", faint: true };
    if (s === "offline")
        return {
            glyph: G.wifiOff,
            text: "Offline. Showing events synced at " + (store.offlineSince ? Dates.hm(store.offlineSince) : "--:--"),
            warn: true,
        };
    if (s === "loading" || store.refreshing)
        return { glyph: G.sync, text: "Syncing " + accounts.length + plural, spin: true };
    if (bad.length) return problem(bad[0], ago);
    const syncText = ago === 0 ? "Synced just now" : "Synced " + ago + " min ago";
    return { glyph: G.checkCircleOutline, text: syncText + ", " + accounts.length + plural };
}

function problem(a, ago) {
    const texts = {
        reauth: a.label + " needs to sign in again",
        blocked: a.label + " blocked by the administrator",
        ics: a.label + " read only (ICS)",
    };
    return {
        glyph: a.state === "ics" ? G.rss : G.accountAlert,
        text: texts[a.state] || a.label + ": " + (a.reason || a.state),
        warn: a.state !== "ics",
        fix: a.state === "reauth" ? "Sign in" : a.state === "blocked" ? "See options" : "",
        account: a,
        after: "· synced " + ago + " min ago",
    };
}
