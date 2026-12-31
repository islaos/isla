pragma Singleton

// The power mode (power-profiles-daemon through Quickshell's PowerProfiles): the three modes with their names, glyphs and hints, set and cycle, and the app that holds one.
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.services.state
import "power.js" as Words

// ANALYSIS 3.6. Modes go by ppd's names ("power-saver", "balanced",
// "performance"). Setting one by hand makes ppd release every hold, as
// powerprofilesctl does. `held` is the first hold ppd reports, with the
// app named for people; GameMode adds what it runs (`while Steam runs`).
Singleton {
    id: root

    readonly property var modes: ["power-saver", "balanced", "performance"]
    readonly property string mode: modes[PowerProfiles.profile] ?? "balanced"
    readonly property bool hasPerformance: PowerProfiles.hasPerformanceProfile
    readonly property var held: {
        const holds = PowerProfiles.holds;
        return holds.length > 0 ? {
            mode: modes[holds[0].profile] ?? "",
            app: appName(holds[0].applicationId)
        } : null;
    }
    // The line under the mode buttons.
    readonly property string hint: held && held.mode === mode ? Words.heldHint(Words.modeName(mode), held.app, GameMode.clientName) : Words.modeHint(mode)

    function name(m) {
        return Words.modeName(m);
    }

    function glyph(m) {
        return m === "power-saver" ? Theme.glyph.powerSaver : m === "performance" ? Theme.glyph.performance : Theme.glyph.balanced;
    }

    function available(m) {
        return m !== "performance" || hasPerformance;
    }

    // `m` is a ppd name, or "saver" for short. False for anything else.
    function set(m) {
        const wanted = m === "saver" ? "power-saver" : m;
        const i = modes.indexOf(wanted);
        if (i < 0 || !available(wanted))
            return false;
        if (wanted !== mode)
            PowerProfiles.profile = i;
        return true;
    }

    // Power saver, Balanced, Performance and round again (the tile, IPC);
    // Performance is skipped where the machine has none. Returns the mode
    // asked for (ppd reports it a moment later).
    function cycle() {
        let i = modes.indexOf(mode);
        do
            i = (i + 1) % modes.length;
        while (!available(modes[i]))
        set(modes[i]);
        return modes[i];
    }

    // An app id for people: its desktop entry's name, else the last word
    // of a reverse-DNS id ("com.feralinteractive.GameMode" is GameMode).
    // Isla's own hold is Game mode's.
    function appName(id) {
        if (id === "Isla") // i18n: not text
            return "Game mode"; // i18n: not text
        const entry = id ? DesktopEntries.byId(id) : null;
        return entry ? entry.name : id.substring(id.lastIndexOf(".") + 1) || qsTrId("power.power.anApp");
    }
}
