// The Power page's words: mode names and hints, the hold line, Keep awake's time left, and a game's name.
.pragma library
.import "../i18n/fill.js" as Sentence

function modeName(m) {
    return m === "power-saver"
        ? qsTrId("power.power.powerSaver")
        : m === "performance"
          ? qsTrId("power.power.performance")
          : qsTrId("power.power.balanced");
}

function modeHint(m) {
    if (m === "power-saver") return qsTrId("power.power.lowerClocksAndQuieterFans");
    if (m === "performance") return qsTrId("power.power.fullClocksForGamesAnd");
    return qsTrId("power.power.theDefaultForDailyWork");
}

// "Held at Performance by GameMode while Steam runs." `app` "Game mode" is
// Isla's own hold.
function heldHint(mode, app, game) {
    const holder = app === "Game mode" ? qsTrId("power.power.gameMode") : app; // i18n: not text
    const line = game ? qsTrId("power.power.heldAtByWhileRuns") : qsTrId("power.power.heldAtBy");
    return Sentence.fill(line, [mode, holder, game]);
}

// Minutes left, whole and rounded up, of a deadline `until` at `now`.
function minutesLeft(until, now) {
    return Math.max(1, Math.ceil((until - now) / 60000));
}

// "52 min", "1 h", "1 h 52 min".
function span(minutes) {
    const h = Math.floor(minutes / 60);
    const m = minutes % 60;
    if (h === 0) return qsTrId("power.power.min").arg(m);
    return m === 0 ? qsTrId("power.power.h").arg(h) : qsTrId("power.power.hMin").arg(h).arg(m);
}

// Keep awake's line on the Power page; `minutes` is -1 until turned off.
function awakeLine(minutes) {
    if (minutes < 0) return qsTrId("power.power.noLockAndNoMonitors");
    if (minutes < 60) return qsTrId("power.power.noLockAndNoMonitorsOff", minutes);
    return qsTrId("power.power.noLockAndNoMonitorsOffFor").arg(span(minutes));
}

// Keep awake's line while off: when the screen locks on idle (`seconds`,
// 0 while nothing locks on idle: another locker, or Never).
function awakeOffLine(seconds) {
    return seconds > 0
        ? qsTrId("power.power.offTheScreenLocksAfter").arg(span(Math.max(1, Math.round(seconds / 60))))
        : qsTrId("power.power.off");
}

// The Keep awake tile's state.
function awakeState(minutes) {
    return minutes < 0 ? qsTrId("power.power.untilOff") : qsTrId("power.power.for").arg(span(minutes));
}

// A GameMode client for people, from its executable: "/usr/bin/steam" is
// Steam.
function gameName(exe) {
    const base = String(exe || "").substring(String(exe || "").lastIndexOf("/") + 1);
    return base ? base.charAt(0).toUpperCase() + base.slice(1) : "";
}
