pragma Singleton

// Annotate: the session on one monitor (tool, ink color, Freeze, its phase), what the toolbar and the IPC ask of it, and the flattened PNG's way out (clipboard, Pictures/Screenshots, the notification).
import QtQuick
import Quickshell
import qs.services.clipboard
import qs.services.core
import qs.services.tools

// The island on `screen` turns into the toolbar (annotate/AnnotateView),
// which loads the drawing layer over that monitor (AnnotateOverlay) only
// while a session runs: closed, nothing of it exists. The layer does the
// work and reports back here; the toolbar and the IPC only ask. A session
// is a screen tool (ToolRun): it never overlaps the color picker or text
// from a region, and from the open launcher it starts once the launcher
// has left the screen, so the frozen copy never has it.
// Phases: "capturing" (the screen copied for Freeze before the toolbar
// shows), "drawing", "output" (Copy or Done flattening), "closing" (Done
// writing the file after the toolbar has gone), "unavailable" (Isla.Ink
// did not load: the island says so for a moment). "" is closed.
Singleton {
    id: root

    // The ink colors: drawing content, not theme tokens.
    readonly property var colors: ["#fb9769", "#49a2fe", "#5ccf8f", "#ffffff"]
    readonly property var colorNames: ["Coral", "Blue", "Green", "White"]
    readonly property var tools: ["pen", "marker", "arrow", "box", "text", "eraser"]

    property string screen: ""
    property string phase: ""
    // The tool and color stay as they were for the next session.
    property string tool: "pen"
    property int color: 0
    property bool frozen: true
    // An image to annotate (the screenshot notification's Annotate)
    // instead of the screen; "" for the screen.
    property string file: ""
    // The island on `screen` hides for the frame the screen is copied in.
    property bool islandHidden: false
    // Strokes on the layer, for Undo.
    property int strokes: 0
    // Copy just copied: its button says so for a moment.
    property bool copied: false
    // The drawing surface while a session runs, for the dev latency hook
    // (dev/annotate); `measure` turns its stamps on.
    property var probe: null
    property bool measure: false

    readonly property bool active: screen !== ""
    readonly property bool toolbar: phase === "drawing" || phase === "output"
    // Drawing, with no screen copy on its way (`islandHidden` is set
    // exactly while one is): Copy, Done and Freeze wait for it.
    readonly property bool idle: phase === "drawing" && !islandHidden
    readonly property string folder: (Quickshell.env("XDG_PICTURES_DIR") || Quickshell.env("HOME") + "/Pictures") + "/Screenshots"

    signal undoAsked
    signal outputAsked(bool done)
    // A toolbar button was used: the drawing layer takes the keyboard back.
    signal toolbarUsed

    // On `screenName`, over the screen or over the image at `path`; false
    // when another screen tool runs or the session is locked. From the
    // launcher the start comes later (ToolRun): a lock in between wins.
    function open(screenName, path) {
        if (active || !screenName || IslaSystem.locked)
            return false;
        return ToolRun.start("annotate", () => {
            if (IslaSystem.locked || !Quickshell.screens.some(s => s.name === screenName)) {
                ToolRun.finish();
                return;
            }
            file = path || "";
            frozen = true;
            copied = false;
            strokes = 0;
            phase = "capturing";
            screen = screenName;
        });
    }

    function cancel() {
        if (active && phase !== "closing")
            finish();
    }

    function undo() {
        if (phase === "drawing")
            undoAsked();
    }

    function copy() {
        if (!idle)
            return;
        phase = "output";
        outputAsked(false);
    }

    function done() {
        if (!idle)
            return;
        phase = "output";
        outputAsked(true);
    }

    // The image annotated is always frozen.
    function toggleFreeze() {
        if (idle && file === "")
            frozen = !frozen;
    }

    function setTool(name) {
        if (tools.includes(name))
            tool = name;
    }

    function setColor(index) {
        if (index >= 0 && index < colors.length)
            color = index;
    }

    // The layer's reports.

    function ready() {
        if (phase === "capturing" || phase === "output")
            phase = "drawing";
    }

    // Done has its image: the toolbar and the layer go while it is written.
    function closing() {
        phase = "closing";
    }

    function unavailable() {
        phase = "unavailable";
        gone.restart();
    }

    // Copy's PNG is written: Copied once the clipboard holds it, and back
    // to drawing.
    function copiedFrom(path) {
        ready();
        Clipboard.copyFile(path, ["--type", "image/png"], () => {
            copied = true;
            copiedReset.restart();
        });
    }

    // Done's PNG is saved: to the clipboard, announced like a screenshot
    // (Open, Folder; a click opens it), and the session ends.
    function savedTo(path) {
        Clipboard.copyFile(path, ["--type", "image/png"], () => Quickshell.execDetached(["sh", "-c", "a=$(notify-send --app-name=Screenshot --icon=\"$1\" --hint=\"string:image-path:$1\" --action=default=Open --action=folder=Folder --wait \"$3\" \"$4\") || exit 0\ncase \"$a\" in default) xdg-open \"$1\" ;; folder) xdg-open \"$2\" ;; esac", "sh", path, folder, "Annotated screenshot", "Copied, and saved to Pictures/Screenshots"]));
        finish();
    }

    function failed(error) {
        console.warn("isla: annotate could not write the image: " + error);
        Quickshell.execDetached(["notify-send", "--app-name=Isla", "The annotated screenshot was not saved", error]);
        if (phase === "closing")
            finish();
        else
            ready();
    }

    // Ends the session, and with it Annotate's turn as the screen tool.
    function finish() {
        gone.stop();
        islandHidden = false;
        phase = "";
        screen = "";
        file = "";
        probe = null;
        if (ToolRun.running === "annotate")
            ToolRun.finish();
    }

    // "Screenshot from 2026-10-24 14-07-31.png", as isla-screenshot names
    // its shots.
    function savePath() {
        return folder + "/Screenshot from " + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss") + ".png";
    }

    function copyPath() {
        return (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/isla/annotate.png";
    }

    Timer {
        id: gone

        interval: 2400
        onTriggered: root.finish()
    }

    Timer {
        id: copiedReset

        interval: 1600
        onTriggered: root.copied = false
    }

    // The lock screen takes the keyboard: a session open under it ends,
    // so no focus grab or drawing layer waits behind it for the unlock.
    Connections {
        target: IslaSystem

        function onLockedChanged() {
            if (IslaSystem.locked)
                root.cancel();
        }
    }

    // Its monitor gone (unplugged, powered off), the session goes with it
    // in any phase: the layer and its writer are gone too, so a Done being
    // written would never report back.
    Connections {
        target: Quickshell

        function onScreensChanged() {
            if (root.active && !Quickshell.screens.some(s => s.name === root.screen))
                root.finish();
        }
    }
}
