// The VPN glance's glyphs and words per connection state, shared by its row, bubble, card and quick actions.
.pragma library
.import "../../services/i18n/fill.js" as Fill

// `v` is the Vpn singleton (qs.services.vpn) everywhere below.
const G = {
    on: String.fromCodePoint(0xF099D),
    off: String.fromCodePoint(0xF099C),
    busy: String.fromCodePoint(0xF11A2),
    alert: String.fromCodePoint(0xF05D6),
    power: String.fromCodePoint(0xF0425),
    fastest: String.fromCodePoint(0xF140B),
    earth: String.fromCodePoint(0xF01E7),
    login: String.fromCodePoint(0xF0342),
    search: String.fromCodePoint(0xF0349),
    clock: String.fromCodePoint(0xF051B),
    key: String.fromCodePoint(0xF0306)
};

// By key ("on", "power", "earth", ...): QML reads functions, not consts.
function glyph(key) {
    return G[key];
}

// The auth challenge read from the Pritunl logs (kept in English), in the interface's language.
function prompt(challenge) {
    return challenge === "Enter password" ? qsTr("Enter password") : qsTr("Enter PIN and OTP"); // i18n: not text
}

// The command's own last line as it came; Isla's two fallbacks are ids, worded here.
function failure(error) {
    if (error === "nordvpn-failed")
        return qsTr("The VPN command failed");
    if (error === "pritunl-start-failed")
        return qsTr("Pritunl failed to start");
    if (error === "pritunl-stop-failed")
        return qsTr("Pritunl failed to stop");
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
    if (v.isPritunl)
        return v.name(id) || "Pritunl"; // i18n: not text
    return id === "" ? qsTr("the fastest server") : v.name(id);
}

// One word or name after "VPN" in the pill, the bubble and the menu head.
function short(v) {
    if (needsLogin(v))
        return qsTr("Log in");
    if (v.state === "connecting")
        return qsTr("Connecting");
    if (v.state === "disconnecting")
        return qsTr("Turning off");
    if (v.on)
        return v.country || qsTr("On");
    return qsTr("Off");
}

// The card head's title and its dim line.
function title(v) {
    if (needsLogin(v))
        return "NordVPN"; // i18n: not text
    if (v.state === "connecting")
        return qsTr("Connecting");
    if (v.state === "disconnecting")
        return qsTr("Turning off");
    return v.on ? v.country || qsTr("VPN on") : qsTr("VPN off");
}

function sub(v) {
    if (needsLogin(v))
        return v.loginPending ? qsTr("Finish the login in your browser") : qsTr("Log in to connect");
    if (v.authProfile)
        return prompt(v.authPrompt);
    if (v.state === "connecting")
        return qsTr("To %1").arg(goal(v, v.target));
    if (v.state === "disconnecting")
        return v.country;
    if (v.on)
        return [v.city, v.ip].filter(s => s !== "").join(", ");
    if (v.isPritunl && !v.preferred)
        return qsTr("No Pritunl profiles");
    return Fill.fill(qsTr("Turn on connects to %1"), [goal(v, v.preferred)]);
}

// The power button's label for the state.
function power(v) {
    if (v.state === "connecting")
        return qsTr("Cancel");
    if (v.state === "disconnecting")
        return qsTr("Turning off");
    return v.on ? qsTr("Turn off") : qsTr("Turn on");
}

// "Connected just now", "Connected for 12 min", "Connected for 2 h 5 min".
function connectedFor(since, now) {
    const min = Math.floor((now - since) / 60000);
    if (since <= 0 || min < 1)
        return qsTr("Connected just now");
    if (min < 60)
        return qsTr("Connected for %1 min").arg(min);
    const rest = min % 60;
    const h = Math.floor(min / 60);
    return rest ? Fill.fill(qsTr("Connected for %1 h %2 min"), [h, rest]) : qsTr("Connected for %1 h").arg(h);
}
