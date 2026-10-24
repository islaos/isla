// The Power page's words: mode names and hints, the hold line, Keep awake's time left, a game's name and the session actions' titles.
.pragma library

function modeName(m) {
    return m === "power-saver" ? "Power saver" : m === "performance" ? "Performance" : "Balanced";
}

function modeHint(m) {
    if (m === "power-saver")
        return "Lower clocks and quieter fans.";
    if (m === "performance")
        return "Full clocks for games and builds. The GPU stays awake.";
    return "The default for daily work.";
}

// "Held at Performance by GameMode while Steam runs."
function heldHint(mode, app, game) {
    return "Held at " + mode + " by " + app + (game ? " while " + game + " runs" : "") + ".";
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
        return m + " min";
    return m === 0 ? h + " h" : h + " h " + m + " min";
}

// Keep awake's line on the Power page; `minutes` is -1 until turned off.
function awakeLine(minutes) {
    if (minutes < 0)
        return "No lock and no monitors off until you turn it off";
    if (minutes < 60)
        return "No lock and no monitors off for " + minutes + (minutes === 1 ? " more minute" : " more minutes");
    return "No lock and no monitors off for " + span(minutes) + " more";
}

// Keep awake's line while off: when the screen locks on idle (`seconds`,
// 0 while nothing locks on idle: Noctalia's lock, or Never).
function awakeOffLine(seconds) {
    return seconds > 0 ? "Off: the screen locks after " + span(Math.max(1, Math.round(seconds / 60))) + " idle" : "Off";
}

// The Keep awake tile's state.
function awakeState(minutes) {
    return minutes < 0 ? "Until off" : "For " + span(minutes);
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
