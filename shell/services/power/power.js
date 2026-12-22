// The Power page's words: mode names and hints, the hold line, Keep awake's time left, a game's name and the session actions' titles.
.pragma library

function modeName(m) {
    return m === "power-saver" ? qsTr("Power saver") : m === "performance" ? qsTr("Performance") : qsTr("Balanced");
}

function modeHint(m) {
    if (m === "power-saver")
        return qsTr("Lower clocks and quieter fans.");
    if (m === "performance")
        return qsTr("Full clocks for games and builds. The GPU stays awake.");
    return qsTr("The default for daily work.");
}

// "Held at Performance by GameMode while Steam runs." `app` "Game mode" is
// Isla's own hold.
function heldHint(mode, app, game) {
    const holder = app === "Game mode" ? qsTr("Game mode") : app;
    const line = game ? qsTr("Held at %1 by %2 while %3 runs.") : qsTr("Held at %1 by %2.");
    const held = line.arg(mode).arg(holder);
    return game ? held.arg(game) : held;
}

// Minutes left, whole and rounded up, of a deadline `until` at `now`.
function minutesLeft(until, now) {
    return Math.max(1, Math.ceil((until - now) / 60000));
}

// "52 min", "1 h", "1 h 52 min".
function span(minutes) {
    const h = Math.floor(minutes / 60);
    const m = minutes % 60;
    if (h === 0)
        return qsTr("%1 min").arg(m);
    return m === 0 ? qsTr("%1 h").arg(h) : qsTr("%1 h %2 min").arg(h).arg(m);
}

// Keep awake's line on the Power page; `minutes` is -1 until turned off.
function awakeLine(minutes) {
    if (minutes < 0)
        return qsTr("No lock and no monitors off until you turn it off");
    if (minutes < 60)
        return qsTr("No lock and no monitors off for %n more minute(s)", "", minutes);
    return qsTr("No lock and no monitors off for %1 more").arg(span(minutes));
}

// Keep awake's line while off: when the screen locks on idle (`seconds`,
// 0 while nothing locks on idle: another locker, or Never).
function awakeOffLine(seconds) {
    return seconds > 0 ? qsTr("Off: the screen locks after %1 idle").arg(span(Math.max(1, Math.round(seconds / 60)))) : qsTr("Off");
}

// The Keep awake tile's state.
function awakeState(minutes) {
    return minutes < 0 ? qsTr("Until off") : qsTr("For %1").arg(span(minutes));
}

// A GameMode client for people, from its executable: "/usr/bin/steam" is
// Steam.
function gameName(exe) {
    const base = String(exe || "").substring(String(exe || "").lastIndexOf("/") + 1);
    return base ? base.charAt(0).toUpperCase() + base.slice(1) : "";
}

// The countdown's words per action.
function action(a) {
    switch (a) {
    case "logout":
        return {
            title: "Log out",
            text: "Your apps close and Hyprland exits."
        };
    case "reboot":
        return {
            title: "Restart",
            text: "Your apps close and the computer starts again."
        };
    }
    return {
        title: "Shut down",
        text: "Your apps close and the computer turns off."
    };
}
