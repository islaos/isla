// AnnotateState: the data of the Annotate session (its properties, the derived flags and the signals the layer and toolbars listen to); Annotate adds the verbs (and the saved-file and path lookups).
import QtQuick
import Quickshell
import qs.services.state
import qs.services.tools
import "../capture/folders.js" as Folders

Singleton {
    id: root

    readonly property var colorNames: ["Coral", "Blue", "Green", "White"] // i18n: not text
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

    // `path` is a PNG Annotate saved this session (exactly that path).
    function savedHere(path) {
        return saved.some(s => s.path === path);
    }

    // The identity `path` had when Annotate saved it; "" when it is not
    // among the last 32 saved (Done then writes over it unchecked).
    function identityOf(path) {
        return saved.find(s => s.path === path)?.identity ?? "";
    }

    // "Screenshot from 2026-10-24 14-07-31.png", as the old isla-screenshot named
    // its shots.
    // Done's file: `target` when it is replaced, else a new name.
    function donePath() {
        return replace ? target : savePath();
    }

    function savePath() {
        return folder + "/Screenshot from " + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss") + ".png"; // i18n: not text
    }

    function copyPath() {
        return (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/isla/annotate.png"; // i18n: not text
    }

    function textPath() {
        return ScreenText.dir + "/region.capture.png";
    }
}
