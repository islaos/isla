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

// A Capture is an Annotate session in the "capture" stage (or "shot" for
// a direct shot): Annotate's layer holds the frozen copy and the
// selection (annotate/ink/Selection), its output writes the PNG
// (InkExport), and Annotate from the bar only turns the stage to "draw"
// on the same copy. The windows on the monitor are read once per session
// (hyprctl), for a click to take one and Alt+Print to find the active one.
// A delay drops the copy, lets the pointer through to the windows and
// counts down in the pill once a second, then copies the screen again.
CaptureSession {
    id: root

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

    // The layer's selection: a drag, a click for the whole screen, or a
    // click on a window (Window).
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

    // The island is up and hears the keys' events: they leave the
    // fallback quickshell.service's stop bound them to (ISLA_SHOT_FALLBACK,
    // modules/shot-fallback.sh). shell.qml calls it once at start.
    function start() {
        const fallback = Quickshell.env("ISLA_SHOT_FALLBACK"); // i18n: not text
        if (fallback)
            Quickshell.execDetached([fallback, "disarm"]);
    }

    // Print and Super+Shift+S's custom event (modules/hyprland.lua): no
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
}
