// The VPN glance's glyphs and words per connection state, shared by its row, bubble, card and quick actions.
.pragma library
.import "../../services/i18n/fill.js" as Fill

// `v` is the Vpn singleton (qs.services.vpn) everywhere below.
const G = {
    on: String.fromCodePoint(0xf099d),
    off: String.fromCodePoint(0xf099c),
    busy: String.fromCodePoint(0xf11a2),
    alert: String.fromCodePoint(0xf05d6),
    power: String.fromCodePoint(0xf0425),
    fastest: String.fromCodePoint(0xf140b),
    earth: String.fromCodePoint(0xf01e7),
    login: String.fromCodePoint(0xf0342),
    search: String.fromCodePoint(0xf0349),
    clock: String.fromCodePoint(0xf051b),
    key: String.fromCodePoint(0xf0306),
};

// By key ("on", "power", "earth", ...): QML reads functions, not consts.
function glyph(key) {
    return G[key];
}

// The auth challenge read from the Pritunl logs (kept in English), in the interface's language.
function prompt(challenge) {
    return challenge === "Enter password" // i18n: not text
        ? qsTrId("glances.words.enterPassword")
        : qsTrId("glances.words.enterPinAndOtp");
}

// The command's own last line as it came; Isla's two fallbacks are ids, worded here.
function failure(error) {
    if (error === "nordvpn-failed") return qsTrId("glances.words.theVpnCommandFailed");
    if (error === "pritunl-start-failed") return qsTrId("glances.words.pritunlFailedToStart");
    if (error === "pritunl-stop-failed") return qsTrId("glances.words.pritunlFailedToStop");
    return error;
}

// The shield for the state: locked when on, turning while busy.
function shield(v) {
    return v.on ? G.on : v.busy ? G.busy : G.off;
}

// The daemon said the account is logged out.
function needsLogin(v) {
    return v.accountKnown && !v.loggedIn;
}

// The target a connect goes to, as a phrase: "Brazil", "the fastest server", or a Pritunl profile name.
function goal(v, id) {
    if (v.isPritunl) return v.name(id) || "Pritunl"; // i18n: not text
    return id === "" ? qsTrId("glances.words.theFastestServer") : v.name(id);
}

// One word or name after "VPN" in the pill, the bubble and the menu head.
function short(v) {
    if (needsLogin(v)) return qsTrId("glances.words.logIn");
    if (v.state === "connecting") return qsTrId("glances.words.connecting");
    if (v.state === "disconnecting") return qsTrId("glances.words.turningOff");
    if (v.on) return v.country || qsTrId("glances.words.on");
    return qsTrId("glances.words.off2");
}

// The card head's title and its dim line.
function title(v) {
    if (needsLogin(v)) return "NordVPN"; // i18n: not text
    if (v.state === "connecting") return qsTrId("glances.words.connecting");
    if (v.state === "disconnecting") return qsTrId("glances.words.turningOff");
    return v.on ? v.country || qsTrId("glances.words.vpnOn") : qsTrId("glances.words.vpnOff");
}

function sub(v) {
    if (needsLogin(v))
        return v.loginPending ? qsTrId("glances.words.finishTheLoginInYour") : qsTrId("glances.words.logInToConnect");
    if (v.authProfile) return prompt(v.authPrompt);
    if (v.state === "connecting") return qsTrId("glances.words.to").arg(goal(v, v.target));
    if (v.state === "disconnecting") return v.country;
    if (v.on) return [v.city, v.ip].filter((s) => s !== "").join(", ");
    if (v.isPritunl && !v.preferred) return qsTrId("glances.words.noPritunlProfiles");
    return Fill.fill(qsTrId("glances.words.turnOnConnectsTo"), [goal(v, v.preferred)]);
}

// The power button's label for the state.
function power(v) {
    if (v.state === "connecting") return qsTrId("glances.words.cancel");
    if (v.state === "disconnecting") return qsTrId("glances.words.turningOff");
    return v.on ? qsTrId("glances.words.turnOff") : qsTrId("glances.words.turnOn");
}

// "Connected just now", "Connected for 12 min", "Connected for 2 h 5 min".
function connectedFor(since, now) {
    const min = Math.floor((now - since) / 60000);
    if (since <= 0 || min < 1) return qsTrId("glances.words.connectedJustNow");
    if (min < 60) return qsTrId("glances.words.connectedForMin").arg(min);
    const rest = min % 60;
    const h = Math.floor(min / 60);
    return rest
        ? Fill.fill(qsTrId("glances.words.connectedForHMin"), [h, rest])
        : qsTrId("glances.words.connectedForH").arg(h);
}
