pragma ComponentBehavior: Bound

// Freeze: the monitor copied once (Quickshell's ScreencopyView, not live) after the island and the strokes have been gone for two frames, then kept under the strokes until Freeze turns off.
import QtQuick
import Quickshell.Wayland
import Isla.Ink
import qs.services.annotate

// take(then) hides the island (Annotate.islandHidden) and, through
// `busy`, the layer's own drawing; once both windows have swapped two
// frames without them (FrameGate; 300 ms at most) a fresh ScreencopyView
// copies the next frame the compositor draws, and then(ok) runs with the
// copy shown. A copy that never comes (2 s) ends with ok false.
Item {
    id: snap

    property var screen
    property Item island
    property bool busy: false
    // The pointer in the copy (Capture's Show the pointer).
    property bool pointer: false
    readonly property bool captured: !busy && ((copy.item as ScreencopyView)?.hasContent ?? false)
    // The copy's size in pixels, for the PNG's resolution; on a rotated
    // monitor its width may be the layer's height, so callers use its area.
    readonly property size sourceSize: (copy.item as ScreencopyView)?.sourceSize ?? Qt.size(0, 0)
    property var after: null
    property int waiting: 0

    function take(then) {
        after = then ?? null;
        busy = true;
        Annotate.islandHidden = true;
        waiting = 2;
        islandGate.wait(2);
        selfGate.wait(2);
        hidden.restart();
    }

    function gated() {
        waiting -= 1;
        if (waiting === 0)
            copyNow();
    }

    function copyNow() {
        hidden.stop();
        islandGate.cancel();
        selfGate.cancel();
        copy.active = false;
        copy.active = true;
        late.restart();
    }

    function copied(ok) {
        late.stop();
        Annotate.islandHidden = false;
        busy = false;
        if (!ok) {
            copy.active = false;
            console.warn("isla: annotate could not copy the screen"); // i18n: not text
        }
        const then = after;
        after = null;
        if (then)
            then(ok);
    }

    // Lets go of the copy, and of a capture still on its way: its gates,
    // its timers and its callback, with the island shown again.
    function drop() {
        hidden.stop();
        late.stop();
        islandGate.cancel();
        selfGate.cancel();
        after = null;
        if (busy) {
            busy = false;
            Annotate.islandHidden = false;
        }
        copy.active = false;
    }

    Loader {
        id: copy

        anchors.fill: parent
        active: false

        sourceComponent: ScreencopyView {
            captureSource: snap.screen
            live: false
            paintCursor: snap.pointer
            onHasContentChanged: if (hasContent && snap.busy)
                snap.copied(true)
        }
    }

    FrameGate {
        id: islandGate

        item: snap.island
        onPassed: snap.gated()
    }

    FrameGate {
        id: selfGate

        item: snap
        onPassed: snap.gated()
    }

    Timer {
        id: hidden

        interval: 300
        onTriggered: snap.copyNow()
    }

    Timer {
        id: late

        interval: 2000
        onTriggered: snap.copied(false)
    }
}
