pragma Singleton

// Whether each output's moving wallpaper plays, and why not: a game, the lock, monitors off, Power saver, Reduced motion, a pause by hand, a fullscreen window or windows filling the monitor; every signal an event, nothing polled.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services.core
import qs.services.display
import qs.services.power
import qs.services.state
import qs.services.system

// docs/wallpaper/README.md, "When it pauses". Hyprland keeps sending frame
// callbacks to a covered background layer, so covered never stops a
// shader by itself: these signals do. `reason(output)` is the first that
// holds, in the order of `reasons`; "" plays. `stopped` (a game) also
// swaps each shader for its poster (WallpaperLayer).
// The toplevels' floating and content type come from `hyprctl clients`
// (lastIpcObject), read again once per batch of the events that change
// them, and only while some output has a moving wallpaper (`watching`):
// with stills only, this costs nothing.
Singleton {
    id: root

    readonly property bool watching: Wallpaper.moving
    // GameMode's clients (isla-system's `gamemode` event), or a window
    // Hyprland marks as a game (`content game` window rules).
    readonly property bool stopped: watching && (GameMode.clients.length > 0 || gameWindow)
    readonly property bool gameWindow: watching && Hyprland.toplevels.values.some(t => t.lastIpcObject?.contentType === "game")
    readonly property bool locked: IslaSystem.locked
    readonly property bool powerSaver: Power.mode === "power-saver"
    // Isla's own Turn off monitors, until the first input after it.
    // isla-idle's monitors off is not mirrored here: it follows D-Bus
    // ScreenSaver inhibits too, which Quickshell's IdleMonitor does not
    // see. A monitor really off sends no frame callbacks, so Qt unexposes
    // the wallpaper's window and ShaderClock stops by itself.
    readonly property bool monitorsOff: forcedOff
    property bool forcedOff: false
    // Paused by hand, per output; not saved.
    property var held: ({})

    // The order a reason wins in. The last three are Pause behind windows.
    readonly property var reasons: ["game", "locked", "monitor-off", "power-saver", "reduced-motion", "paused", "fullscreen", "maximized", "windows"]

    function monitor(output) {
        return Hyprland.monitors.values.find(m => m.name === output) ?? null;
    }

    // What covers the monitor while Pause behind windows is on, from the
    // windows on its workspace or on the special workspace shown over it:
    // "fullscreen" (Hyprland's fullscreen mode 2, Super+Shift+F's
    // `fullscreenstate 2 0`, or a workspace marked fullscreen before its
    // windows were read again), "maximized" (mode 1, Super+F), "windows"
    // (a tiled window, which dwindle grows to fill it); "" for none or
    // only floating ones.
    function covering(output) {
        const m = monitor(output);
        if (!m || !IslaState.saved.wallpaperPauseBehindWindows)
            return "";
        const modes = shownWindows(m).map(ipc => Number(ipc.fullscreen ?? 0) >= 2 ? 2 : Number(ipc.fullscreen ?? 0) === 1 ? 1 : ipc.floating === false ? 0 : -1);
        if (modes.includes(2))
            return "fullscreen"; // i18n: not text
        if (modes.includes(1))
            return "maximized"; // i18n: not text
        if (m.activeWorkspace?.hasFullscreen)
            return "fullscreen"; // i18n: not text
        return modes.includes(0) ? "windows" : ""; // i18n: not text
    }

    // The `hyprctl clients` objects of the windows shown on monitor `m`:
    // its workspace's, and the special workspace's shown over it.
    function shownWindows(m) {
        const ws = m.activeWorkspace;
        const special = Windows.specialOn(m);
        return Hyprland.toplevels.values.filter(t => {
            const w = t.workspace;
            return !!w && ((!!ws && w.id === ws.id) || (special !== "" && w.name === special));
        }).map(t => t.lastIpcObject).filter(ipc => !!ipc && ipc.hidden !== true);
    }

    // Any of covering()'s reasons (the dev hook's `covered`).
    function covered(output) {
        return covering(output) !== "";
    }

    function reason(output) {
        if (!watching || !Wallpaper.motionFor(output))
            return "";
        if (stopped)
            return "game"; // i18n: not text
        if (locked)
            return "locked"; // i18n: not text
        if (monitorsOff)
            return "monitor-off";
        if (powerSaver)
            return "power-saver";
        if (Theme.reducedMotion)
            return "reduced-motion";
        if (held[output])
            return "paused"; // i18n: not text
        return covering(output);
    }

    function playing(output) {
        return watching && !!Wallpaper.motionFor(output) && reason(output) === "";
    }

    // Pause or play by hand on `output` ("" for every one).
    function hold(on, output) {
        const next = Object.assign({}, held);
        for (const name of Wallpaper.targets(output)) {
            if (on)
                next[name] = true;
            else
                delete next[name];
        }
        held = next;
    }

    function refresh() {
        Hyprland.refreshToplevels();
    }

    onWatchingChanged: if (watching)
        refresh()

    Connections {
        target: Hyprland
        enabled: root.watching

        function onRawEvent(event) {
            const n = event.name;
            if (n === "openwindow" || n === "changefloatingmode" || n === "movewindowv2" || n === "fullscreen")
                Qt.callLater(root.refresh);
        }
    }

    Connections {
        target: Screens

        function onTurnedOff() {
            root.forcedOff = true;
            woke.restart();
        }
    }

    // After Turn off monitors: idle a second later, then any input clears
    // it. Input within that second (the monitors already awake) never
    // went idle: `woke` clears it.
    IdleMonitor {
        id: after

        enabled: root.forcedOff
        timeout: 1
        respectInhibitors: false
        onIsIdleChanged: if (!isIdle)
            root.forcedOff = false
    }

    Timer {
        id: woke

        interval: 3000
        onTriggered: if (!after.isIdle)
            root.forcedOff = false
    }
}
