// Pure rules of the accounts cards: account kinds, the wait signature, the ICS address check and the admin request text.
.pragma library

// "Google Workspace" when the address is not a consumer one.
function kindLabel(account) {
    return account && account.kind === "workspace" ? "Google Workspace" : "Google";
}

// What the waiting step compares: a new account or a Calendar switch flipped in GOA.
function signature(accounts) {
    return (accounts || []).map((a) => a.id + ":" + (a.state === "calendarOff" ? "off" : "on")).join(",");
}

function byId(accounts, id) {
    return (accounts || []).find((a) => a.id === id) || null;
}

// A connected account that can take new events: synced through the API.
function usable(account) {
    return !!account && account.connected && account.state !== "blocked" && account.state !== "calendarOff";
}

// The secret iCal address: null while empty, else { ok, message }.
function icsCheck(url) {
    const u = (url || "").trim();
    if (u === "") return null;
    if (/^https:\/\/calendar\.google\.com\/calendar\/ical\/[^/]+\/public\/basic\.ics$/.test(u))
        return {
            ok: false,
            message: "That is the public address: it only works if the calendar is public. Use the secret one.",
        };
    if (/^https:\/\/calendar\.google\.com\/calendar\/ical\/[^/]+\/private-[0-9a-f]{16,}\/basic\.ics$/.test(u))
        return {
            ok: true,
            message: "",
        };
    return {
        ok: false,
        message:
            "This does not look like a Google Calendar secret address (it starts with https://calendar.google.com and ends in /basic.ics).",
    };
}

// The short request a blocked account's owner sends to the admin.
function adminRequest(email) {
    return (
        "Hi! I use Isla, a Linux desktop app that reads my calendar through the GNOME Online Accounts sign in. " +
        'Could you allow the app "GNOME" in API controls > App access control for the account ' +
        email +
        "? It only needs the calendar."
    );
}

// "4 min ago" style age of a sync, from two millisecond times.
function ago(then, now) {
    if (!then) return "";
    const min = Math.max(0, Math.round((now - then) / 60000));
    if (min < 1) return "just now";
    if (min < 60) return min + " min ago";
    const h = Math.round(min / 60);
    return h + (h === 1 ? " hour ago" : " hours ago");
}

// The connect changes to make: [{ id, on }] for the accounts whose switch differs from `connected`, or null when none is chosen.
function toggles(accounts, picks) {
    const chosen = accounts.filter((a) => a.state !== "calendarOff" && picks[a.id] !== false);
    if (chosen.length === 0) return null;
    return accounts
        .map((a) => ({
            id: a.id,
            on: chosen.indexOf(a) >= 0,
            was: a.connected,
        }))
        .filter((t) => t.on !== t.was);
}

// The step the card moves to when the accounts changed under `step` ("" to stay).
function moved(step, changed, count) {
    if (count > 0 && ((step === "waiting" && changed) || step === "none")) return "found";
    return "";
}
