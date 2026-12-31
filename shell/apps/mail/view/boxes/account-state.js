// What an account's state says and offers: sign in again or mail off (Online Accounts), offline, or an error with Try again.
.pragma library
.import "../kit/glyphs.js" as G

// { glyph, title, text, fix: "accounts" | "refresh" | "", fixText } or null when the account is fine.
function of(account) {
    if (!account || account.state === "ok") return null;
    const email = account.email || qsTrId("mail.accountState.thisAccount");
    if (account.state === "reauth")
        return {
            glyph: G.accountKey,
            title: qsTrId("mail.accountState.signInAgain"),
            text: qsTrId("mail.accountState.needsYouToSignIn").arg(email),
            fix: "accounts",
            fixText: qsTrId("mail.accountState.openOnlineAccounts"),
        };
    if (account.state === "mailOff")
        return {
            glyph: G.emailOff,
            title: qsTrId("mail.accountState.mailIsOff"),
            text: qsTrId("mail.accountState.mailIsTurnedOffFor").arg(email),
            fix: "accounts",
            fixText: qsTrId("mail.accountState.openOnlineAccounts"),
        };
    if (account.state === "offline")
        return {
            glyph: G.wifiOff,
            title: qsTrId("mail.accountState.offline"),
            text: qsTrId("mail.accountState.showingSavedMailIslaReconnects"),
            fix: "refresh",
            fixText: qsTrId("mail.accountState.tryAgain"),
        };
    return {
        glyph: G.alert,
        title: qsTrId("mail.accountState.gmailIsntAnswering"),
        text: account.reason || qsTrId("mail.accountState.islaCouldntSync").arg(email),
        fix: "refresh",
        fixText: qsTrId("mail.accountState.tryAgain"),
    };
}
