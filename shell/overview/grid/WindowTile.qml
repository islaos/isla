pragma ComponentBehavior: Bound

// One window in an overview cell, where it sits on its monitor: one frame of it, captured in turn and kept as a tile-sized texture on the GPU, else its app icon on the raised surface; a click focuses it, a drag carries it to another workspace.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.overview
import qs.services.desktop
import qs.services.state
import qs.ui.wave
import "../overview.js" as Plan

// The capture is the switcher's (shell/switcher/strip/WindowPreview): a
// ScreencopyView of Hyprland's toplevel export, not live. Here it holds
// the window's buffer only until a non-live ShaderEffectSource has drawn
// it once into a texture of the tile's size in device pixels, on the GPU
// (no read back to the CPU), then lets it go: 30 windows keep 30 small
// textures, not 30 whole buffers. A non-live layer draws again only when
// asked (scheduleUpdate) and keeps its texture while its source item
// stays, sized, with nothing in it (Qt 6.11, QSGRhiLayer). Captures wait
// for the places (WindowPlaces) and take turns (CaptureQueue); a tile too
// small to read shows the icon.
Item {
    id: tile

    // The HyprlandToplevel.
    property var toplevel: null
    // The ShellScreen its cell miniaturizes, and the cell's box.
    property var screen: null
    property real boxWidth: 224
    property real boxHeight: 126
    property bool capturing: false
    // Its workspace is on screen: it captures first.
    property bool front: false
    property CaptureQueue queue: null
    // The card's DragGhost.
    property DragGhost ghost: null

    // Hyprland's {at, size, floating, fullscreen}, read as the overview
    // opened (WindowPlaces), else what Quickshell last read. Held while
    // the overview is closed (the tile is kept, hidden, between opens):
    // nothing about a window moving reaches it until the next open.
    property var place: null

    Binding on place {
        when: tile.capturing
        value: WindowPlaces.of(tile.toplevel) ?? (tile.toplevel ? tile.toplevel.lastIpcObject : null)
        restoreMode: Binding.RestoreNone
    }
    readonly property var rect: Plan.rectOf(place, screen, Quickshell.screens, boxWidth, boxHeight)
    // The window's own size, so only its own resize captures again.
    readonly property string windowSize: place && place.size ? place.size.join("x") : ""
    readonly property bool big: width >= 48 && height >= 28
    readonly property bool wants: capturing && WindowPlaces.ready && rect !== null && big && toplevel !== null && toplevel.wayland !== null
    // The tile shows its snapshot (one grab it asked for has landed).
    property bool snapped: false
    // It has its capture turn (until finish), and it asked the snapshot
    // for a grab of the frame that came (until the grab lands or finish).
    property bool granted: false
    property bool asked: false

    readonly property string appId: !toplevel ? "" : toplevel.wayland ? toplevel.wayland.appId : String(toplevel.lastIpcObject?.class ?? "")
    readonly property var named: AppIcons.forClass(appId)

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
        if (queue)
            queue.done(tile);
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

    function ask() {
        if (queue && wants)
            queue.ask(tile, front);
    }

    // Unplaced until Hyprland has said where the window is (a window that
    // just opened): then it is not drawn at all, rather than guessed.
    x: rect ? rect.x : 0
    y: rect ? rect.y : 0
    width: rect ? rect.width : 0
    height: rect ? rect.height : 0
    visible: rect !== null
    z: place && place.fullscreen ? 2 : place && place.floating ? 1 : 0

    onWantsChanged: {
        if (wants)
            ask();
        else
            finish();
    }
    // Closed: back to the icon at once, with no fade on frames no one
    // sees; the next open captures again.
    onCapturingChanged: if (!capturing) {
        snapped = false;
        coverFade.jump();
    }
    // The window resized (a move re-tiles its workspace): one new frame
    // once the app has redrawn.
    onWindowSizeChanged: if (snapped)
        recapture.restart()
    Component.onCompleted: ask()
    // A window that closes while dragged takes the drag with it.
    Component.onDestruction: {
        if (queue)
            queue.done(tile);
        if (ghost && ghost.tile === tile)
            ghost.release();
    }

    Timer {
        id: recapture

        interval: 150
        onTriggered: tile.ask()
    }

    Timer {
        id: wait

        interval: 400
        onTriggered: tile.finish()
    }

    Timer {
        id: grabbing

        interval: 500
        onTriggered: tile.finish()
    }

    // The capture: the window's frame until the snapshot has drawn it,
    // then nothing (its buffer goes with captureSource). Never drawn
    // itself (the snapshot hides it).
    ScreencopyView {
        id: copy

        anchors.fill: parent
        live: false
        onHasContentChanged: if (hasContent && captureSource !== null)
            tile.snapshot()
    }

    // The snapshot, made once the tile has its capture turn (so an open
    // creates no render targets beyond the turns), kept while it shows.
    Loader {
        id: snapLoader

        anchors.fill: parent
        active: tile.capturing && (tile.granted || tile.snapped)

        sourceComponent: SnapshotLayer {
            id: layer

            sourceItem: copy
            tileWidth: tile.width
            tileHeight: tile.height
            onPrimedChanged: if (layer.primed && tile.asked)
                layer.scheduleUpdate()
            onGrabbed: tile.grabbed()
        }
    }

    // Until a snapshot lands: the raised surface and the app icon, then a
    // 140 ms crossfade to the snapshot by fading this cover out (the
    // snapshot itself stays fully drawn: a layer under opacity 0 is never
    // processed, so it could not grab), on the overlay's frames alone.
    // Opacity only; reduced motion cuts.
    Rectangle {
        id: cover

        anchors.fill: parent
        color: Theme.raised
        visible: opacity > 0.001

        WaveTween {
            id: coverFade

            target: cover
            prop: "opacity"
            to: tile.snapped ? 0 : 1
            duration: Theme.reducedMotion ? 0 : 140
            easing: Easing.OutCubic
        }

        IconImage {
            anchors.centerIn: parent
            implicitSize: Math.max(12, Math.min(32, Math.floor(Math.min(tile.width, tile.height) * 0.5)))
            backer.sourceSize.width: actualSize * Theme.ui
            backer.sourceSize.height: actualSize * Theme.ui
            source: tile.named.icon
            visible: tile.named.icon !== ""
            asynchronous: true
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: 1
        border.color: Theme.line
    }

    MouseArea {
        id: area

        anchors.fill: parent
        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        drag.target: tile.ghost
        onPressed: mouse => tile.ghost.take(tile, tile.toplevel, mouse.x, mouse.y)
        onReleased: tile.ghost.drop()
        onCanceled: tile.ghost.release()
        onClicked: Overview.focus(tile.toplevel)
        drag.onActiveChanged: if (drag.active)
            tile.ghost.lift()
    }
}
