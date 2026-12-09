// The VPN glance's glyphs and words per connection state, shared by its row, bubble, card and quick actions.
.pragma library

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
        return v.name(id) || "Pritunl";
    return id === "" ? "the fastest server" : v.name(id);
}

// One word or name after "VPN" in the pill, the bubble and the menu head.
function short(v) {
    if (needsLogin(v))
        return "Log in";
    if (v.state === "connecting")
        return "Connecting";
    if (v.state === "disconnecting")
        return "Turning off";
    if (v.on)
        return v.country || "On";
    return "Off";
}

// The card head's title and its dim line.
function title(v) {
    if (needsLogin(v))
        return "NordVPN";
    if (v.state === "connecting")
        return "Connecting";
    if (v.state === "disconnecting")
        return "Turning off";
    return v.on ? v.country || "VPN on" : "VPN off";
}

function sub(v) {
    if (needsLogin(v))
        return v.loginPending ? "Finish the login in your browser" : "Log in to connect";
    if (v.authProfile)
        return v.authPrompt || "Enter PIN and OTP";
    if (v.state === "connecting")
        return "To " + goal(v, v.target);
    if (v.state === "disconnecting")
        return v.country;
    if (v.on)
        return [v.city, v.ip].filter(s => s !== "").join(", ");
    if (v.isPritunl && !v.preferred)
        return "No Pritunl profiles";
    return "Turn on connects to " + goal(v, v.preferred);
}

// The power button's label for the state.
function power(v) {
    if (v.state === "connecting")
        return "Cancel";
    if (v.state === "disconnecting")
        return "Turning off";
    return v.on ? "Turn off" : "Turn on";
}

// "Connected just now", "Connected for 12 min", "Connected for 2 h 5 min".
function connectedFor(since, now) {
    const min = Math.floor((now - since) / 60000);
    if (since <= 0 || min < 1)
        return "Connected just now";
    if (min < 60)
        return "Connected for " + min + " min";
    const rest = min % 60;
    return "Connected for " + Math.floor(min / 60) + " h" + (rest ? " " + rest + " min" : "");
}
