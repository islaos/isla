// Annotate's layer, loaded by URL (the only way into Isla.Ink, so a missing module costs Annotate alone): the frozen screen or the image under the pixelated areas and strokes, Capture's and Crop's selection, the crop's shade, the Text field, the 3 px accent frame, the keys, Freeze, Undo and the output.
import QtQuick
import Isla.Ink
import qs.services.annotate
import qs.services.capture
import qs.services.state

// `sheet` is what the PNG holds: the backdrop, the pixelated areas and
// the strokes. The scrim behind an image, the selection, the shade and
// the frame sit outside it, so a transparent image stays transparent in
// the PNG. It opens on the image, or on the screen copied for Freeze
// (always on at first); Freeze off lets the live screen show through.
// Keys: Esc cancels (in the Text field, drops the text; in Crop, the
// crop; in Capture, its pick list or region first), Enter applies a crop
// or starts a recording, Ctrl+Z undoes, Ctrl+C copies.
FocusScope {
    id: layer

    required property Item island
    required property var screen
    // AnnotateOverlay: a press here takes its focus grab back.
    required property var overlay
    readonly property bool fileMode: Annotate.file !== ""
    readonly property bool capturing: Annotate.stage === "capture" || Annotate.stage === "shot"
    readonly property rect whole: fileMode ? Qt.rect(picture.x, picture.y, picture.width, picture.height) : Qt.rect(0, 0, width, height)
    readonly property rect framed: Annotate.crop.width > 0 ? Annotate.crop : whole

    function keyPressed(event) {
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        const stage = Annotate.stage;
        if (event.key === Qt.Key_Escape)
            Qt.callLater(stage === "crop" ? Annotate.cancelCrop : stage === "capture" ? Capture.back : Annotate.cancel);
        else if (enter && stage === "crop")
            Annotate.applyCrop();
        else if (enter && stage === "capture")
            Capture.record();
        else if (stage === "draw" && ctrl && event.key === Qt.Key_Z)
            Annotate.undo();
        else if (stage === "draw" && ctrl && event.key === Qt.Key_C)
            Annotate.copy();
        else
            return;
        event.accepted = true;
    }

    // A file URL for any path, spaces, '#' and '?' included.
    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    function ready() {
        Annotate.scale = output.pixelScale();
        Annotate.ready();
    }

    focus: true
    Keys.onPressed: event => keyPressed(event)
    Component.onCompleted: {
        Annotate.probe = canvas;
        if (!fileMode)
            snap.take(ok => {
                if (!ok)
                    Annotate.frozen = false;
                ready();
            });
    }
    Component.onDestruction: {
        if (Annotate.probe === canvas)
            Annotate.probe = null;
    }

    Connections {
        target: Annotate

        function onFrozenChanged() {
            if (layer.fileMode || Annotate.phase !== "drawing")
                return;
            if (!Annotate.frozen)
                snap.drop();
            else
                snap.take(ok => {
                    if (!ok)
                        Annotate.frozen = false;
                });
        }

        function onToolChanged() {
            entry.commit();
        }

        function onUndoAsked() {
            if (entry.active)
                entry.cancel();
            else
                canvas.undo();
        }

        function onOutputAsked(kind, area) {
            entry.commit();
            output.run(kind, area);
        }
    }

    // The image annotated, centred and fitted, over the dimmed screen.
    Rectangle {
        anchors.fill: parent
        visible: layer.fileMode
        color: Theme.scrim
    }

    Item {
        id: sheet

        anchors.fill: parent
        opacity: snap.busy ? 0 : 1

        Image {
            id: picture

            readonly property real fit: sourceSize.width > 0 ? Math.min(1, layer.width / sourceSize.width, layer.height / sourceSize.height) : 1

            x: Math.round((layer.width - width) / 2)
            y: Math.round((layer.height - height) / 2)
            width: Math.round(sourceSize.width * fit)
            height: Math.round(sourceSize.height * fit)
            visible: layer.fileMode
            source: layer.fileMode ? layer.fileUrl(Annotate.file) : ""
            asynchronous: true
            cache: false
            onStatusChanged: {
                if (status === Image.Ready) {
                    layer.ready();
                } else if (status === Image.Error) {
                    console.warn("isla: annotate could not open " + Annotate.file);
                    Qt.callLater(Annotate.cancel);
                }
            }
        }

        InkSnap {
            id: snap

            anchors.fill: parent
            screen: layer.screen
            island: layer.island
            pointer: layer.capturing && Capture.pointer
        }

        Pixels {
            anchors.fill: parent
            backdrop: layer.fileMode ? picture : snap
            ink: canvas
        }

        InkCanvas {
            id: canvas

            anchors.fill: parent
            tool: Annotate.tool
            color: Annotate.colors[Annotate.color]
            interactive: Annotate.phase === "drawing" && Annotate.stage === "draw" && !snap.busy
            measure: Annotate.measure
            // The pointer stays out of the screen copy (a software
            // cursor would be in it), unless Capture asks for it.
            cursorHidden: snap.busy && !snap.pointer
            cursorShown: snap.busy && snap.pointer
            onPressed: {
                entry.commit();
                layer.overlay.grabbed = true;
            }
            onTextRequested: (x, y) => entry.begin(x, y)
            onCountChanged: Annotate.strokes = count
            onPixelsChanged: Annotate.pixels = pixels.length
            onLastIdChanged: Annotate.lastStroke = lastId
        }

        TextEntry {
            id: entry

            color: canvas.color
            onCommitted: (x, y, text) => canvas.addText(x, y, text, entry.font, canvas.color)
            onClosed: layer.forceActiveFocus()
        }
    }

    // What a crop leaves out, dimmed (the PNG holds only what is inside).
    CropShade {
        anchors.fill: parent
        crop: Annotate.stage === "draw" ? Annotate.crop : Qt.rect(0, 0, 0, 0)
    }

    // HANDOFF: a frozen screen gets a 3 px accent frame, inside the
    // monitor's edge; the image annotated or a crop, just outside its own.
    Rectangle {
        readonly property bool outside: layer.fileMode || Annotate.crop.width > 0

        x: outside ? layer.framed.x - 3 : 0
        y: outside ? layer.framed.y - 3 : 0
        width: outside ? layer.framed.width + 6 : layer.width
        height: outside ? layer.framed.height + 6 : layer.height
        visible: Annotate.stage !== "crop" && !snap.busy && (layer.fileMode ? picture.status === Image.Ready : Annotate.frozen && snap.captured)
        color: "transparent"
        border.width: 3
        border.color: Theme.accent
    }

    Selection {
        anchors.fill: parent
        whole: layer.whole
        hidden: snap.busy
    }

    InkOutput {
        id: output

        sheet: sheet
        snap: snap
        picture: layer.fileMode ? picture : null
    }
}
