pragma Singleton

// Capture: the bar the island becomes over the frozen screen (Print, Super+Shift+S): a screenshot of an area, a window or the monitor, a recording of a region or the monitor, text from a region, Annotate and the color picker from there, the delay before each, and the direct shots (Shift+Print, Alt+Print).
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.apps.files
import qs.apps.viewer
import qs.services.annotate
import qs.services.core
import qs.services.recorder
import qs.services.state
import qs.services.tools
import "folders.js" as Folders

// A Capture is an Annotate session in the "capture" stage (or "shot" for
// a direct shot): Annotate's layer holds the frozen copy and the
// selection (annotate/ink/Selection), its output writes the PNG
// (InkExport), and Annotate from the bar only turns the stage to "draw"
// on the same copy. The windows on the monitor are read once per session
// (hyprctl), for a click to take one and Alt+Print to find the active one.
// A delay drops the copy, lets the pointer through to the windows and
// counts down in the pill once a second, then copies the screen again.
Singleton {
    id: root

    // "screenshot" or "record".
    property string mode: "screenshot"
    // A screenshot's "area", "window", "monitor" or "text" (text from a
    // region); a recording's "region" or "monitor".
    property string target: "area"
    // "" (choosing), "region" (a recording's region, adjustable until
    // Record) or "countdown".
    property string phase: ""
    property rect region: Qt.rect(0, 0, 0, 0)
    // The countdown's seconds left.
    property int left: 0
    // The windows on the session's monitor, topmost first, and the active
    // one, in layer coordinates.
    property var windows: []
    property rect activeWindow: Qt.rect(0, 0, 0, 0)
    property bool listed: false
    // The pick list over the screen ("audio", "options", "folder", ""),
    // under the bar button at `menuX` on the monitor.
    property string menu: ""
    property real menuX: 0
    // A direct shot's target ("monitor", "window") until its copy is in.
    property string direct: ""
    property var pending: null

    readonly property bool active: Annotate.active && Annotate.stage === "capture"
    readonly property int delay: [0, 3, 10].includes(IslaState.saved.captureDelay) ? IslaState.saved.captureDelay : 0
    readonly property bool pointer: mode === "record" ? IslaState.saved.recordPointer : IslaState.saved.capturePointer
    readonly property string folderKind: mode === "record" ? "record" : "shot"
    readonly property string folderKey: mode === "record" ? IslaState.saved.recordFolder : IslaState.saved.captureFolder
    readonly property string folderLabel: Folders.label(folderKind, folderKey)

    // `what` "screenshot", "record" or "text"; false when a screen tool
    // runs or the session is locked.
    function open(screenName, what) {
        if (Annotate.active)
            return false;
        reset();
        mode = what === "record" ? "record" : "screenshot";
        target = what === "record" ? "region" : what === "text" ? "text" : "area";
        if (!Annotate.open(screenName, "", "capture"))
            return false;
        list(screenName);
        return true;
    }

    // Shift+Print ("monitor") and Alt+Print ("window", the active one):
    // the copy, then the shot, with no bar.
    function shoot(screenName, what) {
        if (Annotate.active)
            return false;
        reset();
        mode = "screenshot";
        direct = what === "window" ? "window" : "monitor";
        if (!Annotate.open(screenName, "", "shot")) {
            direct = "";
            return false;
        }
        list(screenName);
        return true;
    }

    function setMode(m) {
        menu = "";
        phase = "";
        mode = m === "record" ? "record" : "screenshot";
        target = mode === "record" ? "region" : "area";
    }

    // Monitor takes the shot at once; a recording's Monitor waits for
    // Record.
    function setTarget(t) {
        menu = "";
        phase = "";
        target = t;
        if (t === "monitor" && mode === "screenshot")
            go(() => Annotate.output("shot", Qt.rect(0, 0, 0, 0)));
    }

    // The layer's selection: a drag or a click on a window.
    function picked(rect) {
        menu = "";
        if (mode === "record") {
            region = rect;
            phase = "region";
        } else {
            go(() => Annotate.output(target === "text" ? "text" : "shot", rect));
        }
    }

    function record() {
        if (mode !== "record" || Recorder.phase !== "idle" || (target === "region" && phase !== "region"))
            return;
        go(startRecording);
    }

    function startRecording() {
        const s = Quickshell.screens.find(x => x.name === Annotate.screen);
        if (!s)
            return;
        const r = region;
        const at = target === "monitor" ? s.name : Math.round(r.width) + "x" + Math.round(r.height) + "+" + Math.round(r.x + s.x) + "+" + Math.round(r.y + s.y);
        Annotate.finish();
        Recorder.startAt(at, s.name, "last");
    }

    function stopRecording() {
        Annotate.cancel();
        Recorder.stop();
    }

    function annotate() {
        menu = "";
        Annotate.stage = "draw";
    }

    // The picker freezes the screen itself: it starts once this layer has
    // left it.
    function pickColor() {
        Annotate.cancel();
        later.start();
    }

    // Options' last capture, a shot or a recording, opens in Isla Viewer
    // on the same monitor once Capture's layer has left it. When the
    // viewer does not open it (no player, locked), a shot opens in
    // Annotate and a recording in Isla Files, as before the viewer.
    function openLast() {
        const screen = Annotate.screen;
        const record = mode === "record";
        const path = record ? Recorder.lastFile : Annotate.lastSaved;
        Annotate.cancel();
        if (path !== "")
            Qt.callLater(() => {
                if (Viewer.open(path, screen) === "opened")
                    return;
                if (record)
                    Files.show("items", [path]);
                else
                    Annotate.open(screen, path);
            });
    }

    // Esc: the pick list, then a recording's region, then the session.
    function back() {
        if (menu !== "")
            menu = "";
        else if (phase === "region")
            phase = "";
        else
            Annotate.cancel();
    }

    function openMenu(kind, x) {
        menuX = x;
        menu = menu === kind ? "" : kind;
    }

    function setPref(key, value) {
        IslaState.file.batch(() => IslaState.setIslandPref(key, value));
    }

    // The action now, or after the delay with the screen live again.
    function go(action) {
        menu = "";
        if (delay === 0) {
            action();
            return;
        }
        pending = action;
        left = delay;
        phase = "countdown";
        Annotate.frozen = false;
        tick.restart();
    }

    function list(screenName) {
        cmd.run("printf '{\"monitors\":%s,\"clients\":%s,\"active\":%s}' \"$(hyprctl -j monitors)\" \"$(hyprctl -j clients)\" \"$(hyprctl -j activewindow)\"", [], (code, out) => {
            let all = null;
            try {
                all = JSON.parse(out);
            } catch (e) {}
            const m = all ? all.monitors.find(x => x.name === screenName) : null;
            if (m) {
                const ws = [m.activeWorkspace?.id, m.specialWorkspace?.id].filter(id => id);
                const rect = c => Qt.rect(c.at[0] - m.x, c.at[1] - m.y, c.size[0], c.size[1]);
                const shown = all.clients.filter(c => c.mapped && !c.hidden && ws.includes(c.workspace?.id));
                shown.sort((a, b) => (b.workspace.id < 0) - (a.workspace.id < 0) || b.fullscreen - a.fullscreen || b.floating - a.floating || a.focusHistoryID - b.focusHistoryID);
                windows = shown.map(rect);
                const act = shown.find(c => c.address === all.active?.address);
                activeWindow = act ? rect(act) : Qt.rect(0, 0, 0, 0);
            }
            listed = true;
            shootDirect();
        });
    }

    // A direct shot once both its copy and the windows are in.
    function shootDirect() {
        if (direct === "" || !listed || Annotate.stage !== "shot" || !Annotate.idle)
            return;
        const what = direct;
        direct = "";
        if (what === "window" && activeWindow.width <= 0)
            Annotate.cancel();
        else
            Annotate.output("shot", what === "window" ? activeWindow : Qt.rect(0, 0, 0, 0));
    }

    function reset() {
        tick.stop();
        later.stop();
        phase = "";
        menu = "";
        pending = null;
        direct = "";
        listed = false;
        windows = [];
        activeWindow = Qt.rect(0, 0, 0, 0);
        region = Qt.rect(0, 0, 0, 0);
    }

    CommandQueue {
        id: cmd
    }

    Timer {
        id: tick

        interval: 1000
        repeat: true
        onTriggered: {
            root.left -= 1;
            if (root.left > 0)
                return;
            stop();
            root.phase = "";
            const action = root.pending;
            root.pending = null;
            if (action)
                action();
        }
    }

    Timer {
        id: later

        interval: 150
        onTriggered: ScreenColor.pick()
    }

    Connections {
        target: Annotate

        function onActiveChanged() {
            if (!Annotate.active)
                root.reset();
        }

        function onPhaseChanged() {
            root.shootDirect();
        }
    }

    // The island is up and hears the keys' events: they leave the
    // fallback quickshell.service's stop bound them to (ISLA_SHOT_FALLBACK,
    // modules/shot-fallback.sh). shell.qml calls it once at start.
    function start() {
        const fallback = Quickshell.env("ISLA_SHOT_FALLBACK");
        if (fallback)
            Quickshell.execDetached([fallback, "disarm"]);
    }

    // Print and Super+Shift+S's custom event (modules/hyprland.conf): no
    // process starts per press. "open WHAT" toggles the bar on the
    // focused monitor; "shot WHAT" saves at once.
    function command(words) {
        const [verb, what] = words.split(" ");
        const screen = Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? "";
        if (verb === "open" && active)
            Annotate.cancel();
        else if (verb === "open")
            open(screen, what);
        else if (verb === "shot")
            shoot(screen, what);
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "custom" && event.data.startsWith("isla-capture "))
                root.command(event.data.substring(13));
        }
    }
}
