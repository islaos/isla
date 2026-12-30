// What an account's state says and offers: sign in again or mail off (Online Accounts), offline, or an error with Try again.
.pragma library
.import "../kit/glyphs.js" as G

// { glyph, title, text, fix: "accounts" | "refresh" | "", fixText } or null when the account is fine.
function of(account) {
    if (!account || account.state === "ok") return null;
    const email = account.email || qsTr("This account");
    if (account.state === "reauth")
        return {
            glyph: G.accountKey,
            title: qsTr("Sign in again"),
            text: qsTr("%1 needs you to sign in again in Online Accounts.").arg(email),
            fix: "accounts",
            fixText: qsTr("Open Online Accounts"),
        };
    if (account.state === "mailOff")
        return {
            glyph: G.emailOff,
            title: qsTr("Mail is off"),
            text: qsTr("Mail is turned off for %1 in Online Accounts.").arg(email),
            fix: "accounts",
            fixText: qsTr("Open Online Accounts"),
        };
    if (account.state === "offline")
        return {
            glyph: G.wifiOff,
            title: qsTr("Offline"),
            text: qsTr("Showing saved mail. Isla reconnects by itself."),
            fix: "refresh",
            fixText: qsTr("Try again"),
        };
    return {
        glyph: G.alert,
        title: qsTr("Gmail isn't answering"),
        text: account.reason || qsTr("Isla couldn't sync %1.").arg(email),
        fix: "refresh",
        fixText: qsTr("Try again"),
    };
}
