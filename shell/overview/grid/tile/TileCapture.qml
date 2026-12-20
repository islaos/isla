pragma ComponentBehavior: Bound

// A window tile's capture: one frame of the window in its turn, drawn once into a snapshot texture and then released.
import QtQuick
import Quickshell.Wayland

// The tile's WindowTile hands it the toplevel and `capturing`, calls
// grant() on its turn (CaptureQueue) and finish() to give it up.
Item {
    id: capture

    property var toplevel: null
    property bool capturing: false
    // The tile shows its snapshot (one grab it asked for has landed).
    property bool snapped: false
    // It has its capture turn (until finish), and it asked the snapshot
    // for a grab of the frame that came (until the grab lands or finish).
    property bool granted: false
    property bool asked: false

    // The turn is over: the queue may go on.
    signal turnEnded

    // CaptureQueue's turn: one frame of the window. A window Hyprland
    // does not render (one never shown since its workspace moved monitor)
    // sends no frame: its turn ends after `wait`, and it keeps its icon.
    function grant() {
        granted = true;
        copy.captureSource = toplevel && toplevel.wayland ? toplevel.wayland : null;
        if (copy.captureSource === null)
            finish();
        else
            wait.restart();
    }

    function finish() {
        wait.stop();
        grabbing.stop();
        asked = false;
        granted = false;
        copy.captureSource = null;
        turnEnded();
    }

    // The frame came: it is drawn once into the snapshot's texture, and
    // the capture holds its buffer until that is done
    // (scheduledUpdateCompleted), or `grabbing` gives up on it. The
    // snapshot grabs as soon as it is primed (SnapshotLayer).
    function snapshot() {
        wait.stop();
        grabbing.restart();
        asked = true;
        const layer = snapLoader.item as SnapshotLayer;
        if (layer && layer.primed)
            layer.scheduleUpdate();
    }

    // A grab landed. Only one the tile asked for, while its capture still
    // holds the frame, is the window's: a grab after `finish` (the guard
    // ran first) drew an empty source, and the tile keeps what it showed.
    function grabbed() {
        if (!asked || copy.captureSource === null)
            return;
        snapped = true;
        finish();
    }

    Timer {
        id: wait

        interval: 400
        onTriggered: capture.finish()
    }

    Timer {
        id: grabbing

        interval: 500
        onTriggered: capture.finish()
    }

    // The capture: the window's frame until the snapshot has drawn it,
    // then nothing (its buffer goes with captureSource). Never drawn
    // itself (the snapshot hides it).
    ScreencopyView {
        id: copy

        anchors.fill: parent
        live: false
        onHasContentChanged: if (hasContent && captureSource !== null)
            capture.snapshot()
    }

    // The snapshot, made once the tile has its capture turn (so an open
    // creates no render targets beyond the turns), kept while it shows.
    Loader {
        id: snapLoader

        anchors.fill: parent
        active: capture.capturing && (capture.granted || capture.snapped)

        sourceComponent: SnapshotLayer {
            id: layer

            sourceItem: copy
            tileWidth: capture.width
            tileHeight: capture.height
            onPrimedChanged: if (layer.primed && capture.asked)
                layer.scheduleUpdate()
            onGrabbed: capture.grabbed()
        }
    }
}
