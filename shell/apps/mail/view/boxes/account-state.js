// What an account's state says and offers: sign in again or mail off (Online Accounts), offline, or an error with Try again.
.pragma library
.import "../kit/glyphs.js" as G

// { glyph, title, text, fix: "accounts" | "refresh" | "", fixText } or null when the account is fine.
function of(account) {
    if (!account || account.state === "ok") return null;
    const email = account.email || "This account";
    if (account.state === "reauth")
        return {
            glyph: G.accountKey,
            title: "Sign in again",
            text: email + " needs you to sign in again in Online Accounts.",
            fix: "accounts",
            fixText: "Open Online Accounts",
        };
    if (account.state === "mailOff")
        return {
            glyph: G.emailOff,
            title: "Mail is off",
            text: "Mail is turned off for " + email + " in Online Accounts.",
            fix: "accounts",
            fixText: "Open Online Accounts",
        };
    if (account.state === "offline")
        return {
            glyph: G.wifiOff,
            title: "Offline",
            text: "Showing saved mail. Isla reconnects by itself.",
            fix: "refresh",
            fixText: "Try again",
        };
    return {
        glyph: G.alert,
        title: "Gmail isn't answering",
        text: account.reason || "Isla couldn't sync " + email + ".",
        fix: "refresh",
        fixText: "Try again",
    };
}
