pragma Singleton

// Annotate: the session over one monitor (Capture's bar, the drawing tools, Crop, or a direct shot), its tool, ink color, Freeze, crops and phase, what the toolbars and the IPC ask of it, and the PNG's way out (clipboard, the folder, the notification, or text from it).
import Quickshell
import qs.services.clipboard
import qs.services.core
import qs.services.state
import qs.services.tools
import "../capture/folders.js" as Folders
import "annotate-ops.js" as Ops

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
AnnotateState {
    id: root

    // The ink colors: drawing content, not theme tokens.
    readonly property var colors: ["#fb9769", "#49a2fe", "#5ccf8f", "#ffffff"]

    // On `screenName`, over the screen or over the image at `path`, in
    // `stage` ("draw" unless given); false when another screen tool runs
    // or the session is locked. From the launcher the start comes later
    // (ToolRun): a lock in between wins. `replace` (the notification's
    // Edit) makes Done write over `target`, or over the image without
    // one, as satty's Edit did; otherwise Done saves a new shot.
    function open(screenName, path, stage, replace, target) {
        if (active || !screenName || IslaSystem.locked)
            return false;
        return ToolRun.start("annotate", () => { // i18n: not text
            if (IslaSystem.locked || !Quickshell.screens.some(s => s.name === screenName)) {
                ToolRun.finish();
                return;
            }
            Ops.begin(root, screenName, path, stage, replace, target);
        });
    }

    function cancel() {
        if (active && phase !== "closing")
            finish();
    }

    function undo() {
        Ops.undo(root);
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
        Ops.beginCrop(root);
    }

    function applyCrop() {
        Ops.applyCrop(root);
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
        guards.armGone();
    }

    // Copy's PNG is written: Copied once the clipboard holds it, and back
    // to drawing.
    function copiedFrom(path) {
        ready();
        Clipboard.copyFile(path, ["--type", "image/png"], () => {
            copied = true;
            guards.armCopied();
        });
    }

    // A saved PNG: to the clipboard, announced with Open, Edit and Folder,
    // and the session ends. `identity` is the file's as written.
    function savedTo(path, kind, identity) {
        const dir = path.substring(0, path.lastIndexOf("/"));
        const where = dir === folder ? Folders.label("shot", IslaState.saved.captureFolder) : dir.replace(Quickshell.env("HOME") + "/", ""); // i18n: not text
        Ops.remember(root, path, identity);
        Clipboard.copyFile(path, ["--type", "image/png"], () => ShotNotice.show(path, dir, kind === "shot" ? qsTrId("annotate.annotate.screenshotCaptured") : qsTrId("annotate.annotate.annotatedScreenshot"), where));
        finish();
    }

    // Text from a region: the crop is read once the session has ended.
    function readText(path) {
        finish();
        ScreenText.read(path);
    }

    // `shown` is InkOutput's reason in the chosen language; the writer's own stay as they come.
    function failed(error, shown) {
        console.warn("isla: annotate could not write the image: " + error); // i18n: not text
        Quickshell.execDetached(["notify-send", "--app-name=Isla", qsTrId("annotate.annotate.theScreenshotWasNotSaved"), shown ?? error]);
        if (phase === "closing")
            finish();
        else
            ready();
    }

    // Ends the session, and with it Annotate's turn as the screen tool.
    function finish() {
        guards.stopGone();
        Ops.clear(root);
        if (ToolRun.running === "annotate")
            ToolRun.finish();
    }

    AnnotateGuards {
        id: guards

        session: root
    }
}
