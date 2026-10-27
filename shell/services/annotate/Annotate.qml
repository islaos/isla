pragma Singleton

// Annotate: the session over one monitor (Capture's bar, the drawing tools, Crop, or a direct shot), its tool, ink color, Freeze, crops and phase, what the toolbars and the IPC ask of it, and the PNG's way out (clipboard, the folder, the notification, or text from it).
import QtQuick
import Quickshell
import qs.services.clipboard
import qs.services.core
import qs.services.state
import qs.services.tools
import "../capture/folders.js" as Folders

// The island on `screen` turns into a toolbar (annotate/AnnotateView),
// which loads the layer over that monitor (AnnotateOverlay) only while a
// session runs: closed, nothing of it exists. The layer does the work
// and reports back here; the toolbars and the IPC only ask. A session
// is a screen tool (ToolRun): it never overlaps the color picker or text
// from a region, and from the open launcher it starts once the launcher
// has left the screen, so the frozen copy never has it.
// Phases: "capturing" (the screen copied for Freeze before the toolbar
// shows), "drawing", "output" (Copy or Done flattening), "closing" (the
// file being written after the toolbar has gone), "unavailable" (Isla.Ink
// did not load: the island says so for a moment). "" is closed.
// Stages: "draw" (the drawing tools), "crop" (Crop's frame and bar),
// "capture" (Capture's bar, services/capture), "shot" (Capture's direct
// shot: no bar). Capture's stages turn into "draw" with Annotate.
Singleton {
    id: root

    // The ink colors: drawing content, not theme tokens.
    readonly property var colors: ["#fb9769", "#49a2fe", "#5ccf8f", "#ffffff"]
    readonly property var colorNames: ["Coral", "Blue", "Green", "White"]
    readonly property var tools: ["pen", "marker", "arrow", "box", "text", "pixelate", "eraser"]

    property string screen: ""
    property string phase: ""
    property string stage: "draw"
    // The tool and color stay as they were for the next session.
    property string tool: "pen"
    property int color: 0
    property bool frozen: true
    // An image to annotate (the screenshot notification's Edit) instead of
    // the screen; "" for the screen. `target` is where Done writes over
    // (`replace`): the image itself, or the file it was exported from.
    property string file: ""
    property string target: ""
    property bool replace: false
    // The island on `screen` hides for the frame the screen is copied in.
    property bool islandHidden: false
    // Strokes on the layer (pixelated areas among them), for Undo, and
    // the newest one's id (InkCanvas.lastId).
    property int strokes: 0
    property int pixels: 0
    property real lastStroke: 0
    // The crop applied (layer coordinates; empty: none), and the ones
    // before it as { rect, last }: Undo takes a crop back once no stroke
    // newer than it (an id above `last`) remains, whatever the eraser
    // took meanwhile. `cropDraft` is the frame being set in the crop
    // stage, `cropRatio` its width to height (0: free, as each crop
    // starts).
    property rect crop: Qt.rect(0, 0, 0, 0)
    property var crops: []
    property rect cropDraft: Qt.rect(0, 0, 0, 0)
    property real cropRatio: 0
    // Pixels per layer unit of what is annotated (the layer sets it).
    property real scale: 1
    // Copy just copied: its button says so for a moment.
    property bool copied: false
    // The last PNG saved, for Capture's Options, and every one saved this
    // session as {path, identity} (InkExport.identityOf: device, inode,
    // size, mtime): the viewer's Edit saves over those only, and Done
    // writes over one only while it is still that same file.
    property string lastSaved: ""
    property var saved: []
    // The drawing surface while a session runs, for the dev latency hook
    // (dev/annotate); `measure` turns its stamps on.
    property var probe: null
    property bool measure: false

    readonly property bool active: screen !== ""
    readonly property bool toolbar: phase === "drawing" || phase === "output"
    // Drawing, with no screen copy on its way (`islandHidden` is set
    // exactly while one is): Copy, Done, Freeze and Crop wait for it.
    readonly property bool idle: phase === "drawing" && !islandHidden
    // Freeze turns off only with nothing that needs the copy under it.
    readonly property bool canThaw: file === "" && pixels === 0 && crops.length === 0 && tool !== "pixelate"
    readonly property string folder: Folders.path("shot", IslaState.saved.captureFolder, n => Quickshell.env(n))

    signal undoAsked
    // kind: "copy", "done" (saved, Annotate's), "shot" (saved, Capture's)
    // or "text" (read by ScreenText); `area` in layer coordinates, empty
    // for all of it.
    signal outputAsked(string kind, rect area)
    // A toolbar button was used: the layer takes the keyboard back.
    signal toolbarUsed

    // On `screenName`, over the screen or over the image at `path`, in
    // `stage` ("draw" unless given); false when another screen tool runs
    // or the session is locked. From the launcher the start comes later
    // (ToolRun): a lock in between wins. `replace` (the notification's
    // Edit) makes Done write over `target`, or over the image without
    // one, as satty's Edit did; otherwise Done saves a new shot.
    function open(screenName, path, stage, replace, target) {
        if (active || !screenName || IslaSystem.locked)
            return false;
        return ToolRun.start("annotate", () => {
            if (IslaSystem.locked || !Quickshell.screens.some(s => s.name === screenName)) {
                ToolRun.finish();
                return;
            }
            file = path || "";
            root.target = replace && file !== "" ? (target || file) : "";
            root.replace = root.target !== "";
            root.stage = stage || "draw";
            frozen = true;
            copied = false;
            strokes = 0;
            pixels = 0;
            lastStroke = 0;
            crop = Qt.rect(0, 0, 0, 0);
            crops = [];
            phase = "capturing";
            screen = screenName;
        });
    }

    function cancel() {
        if (active && phase !== "closing")
            finish();
    }

    function undo() {
        if (phase !== "drawing" || stage !== "draw")
            return;
        const last = crops[crops.length - 1];
        if (last && lastStroke <= last.last) {
            crop = last.rect;
            crops = crops.slice(0, -1);
        } else {
            undoAsked();
        }
    }

    function copy() {
        if (idle && stage === "draw")
            output("copy", crop);
    }

    function done() {
        if (idle && stage === "draw")
            output("done", crop);
    }

    // Capture's shots and text go out here too.
    function output(kind, area) {
        if (!idle)
            return;
        phase = "output";
        outputAsked(kind, area);
    }

    // The image annotated is always frozen.
    function toggleFreeze() {
        if (idle && stage === "draw" && (!frozen || canThaw))
            frozen = !frozen;
    }

    // Pixelate needs the copy under it: choosing it freezes the screen.
    function setTool(name) {
        if (!tools.includes(name))
            return;
        tool = name;
        if (name === "pixelate" && idle)
            frozen = true;
    }

    function setColor(index) {
        if (index >= 0 && index < colors.length)
            color = index;
    }

    // Crop: the frame over what is annotated (or the last crop), then
    // Apply or Cancel back to drawing. It crops the frozen copy.
    function beginCrop() {
        if (!idle || stage !== "draw")
            return;
        frozen = true;
        cropRatio = 0;
        cropDraft = crop;
        stage = "crop";
    }

    function applyCrop() {
        if (stage !== "crop")
            return;
        if (cropDraft.width >= 1 && cropDraft.height >= 1) {
            crops = crops.concat([
                {
                    // A copy: a rect read off a property stays bound to it.
                    rect: Qt.rect(crop.x, crop.y, crop.width, crop.height),
                    last: lastStroke
                }
            ]);
            crop = cropDraft;
        }
        stage = "draw";
    }

    function cancelCrop() {
        if (stage === "crop")
            stage = "draw";
    }

    // The layer's reports.

    function ready() {
        if (phase === "capturing" || phase === "output")
            phase = "drawing";
    }

    // The image is grabbed: the toolbar and the layer go while it is
    // written.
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

    // A saved PNG: to the clipboard, announced with Open, Edit and Folder,
    // and the session ends. `identity` is the file's as written.
    function savedTo(path, kind, identity) {
        const dir = path.substring(0, path.lastIndexOf("/"));
        const where = dir === folder ? Folders.label("shot", IslaState.saved.captureFolder) : dir.replace(Quickshell.env("HOME") + "/", "");
        lastSaved = path;
        saved = saved.filter(s => s.path !== path).concat([
            {
                "path": path,
                "identity": identity
            }
        ]).slice(-32);
        Clipboard.copyFile(path, ["--type", "image/png"], () => ShotNotice.show(path, dir, kind === "shot" ? "Screenshot captured" : "Annotated screenshot", where));
        finish();
    }

    // `path` is a PNG Annotate saved this session (exactly that path).
    function savedHere(path) {
        return saved.some(s => s.path === path);
    }

    // The identity `path` had when Annotate saved it; "" when it is not
    // among the last 32 saved (Done then writes over it unchecked).
    function identityOf(path) {
        return saved.find(s => s.path === path)?.identity ?? "";
    }

    // Text from a region: the crop is read once the session has ended.
    function readText(path) {
        finish();
        ScreenText.read(path);
    }

    function failed(error) {
        console.warn("isla: annotate could not write the image: " + error);
        Quickshell.execDetached(["notify-send", "--app-name=Isla", "The screenshot was not saved", error]);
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
        target = "";
        replace = false;
        stage = "draw";
        probe = null;
        if (ToolRun.running === "annotate")
            ToolRun.finish();
    }

    // "Screenshot from 2026-10-24 14-07-31.png", as the old isla-screenshot named
    // its shots.
    // Done's file: `target` when it is replaced, else a new name.
    function donePath() {
        return replace ? target : savePath();
    }

    function savePath() {
        return folder + "/Screenshot from " + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss") + ".png";
    }

    function copyPath() {
        return (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/isla/annotate.png";
    }

    function textPath() {
        return ScreenText.dir + "/region.capture.png";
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
    // so no focus grab or layer waits behind it for the unlock.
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
