pragma ComponentBehavior: Bound

// One window in an overview cell, where it sits on its monitor: one frame of it, captured in turn and kept as a tile-sized texture on the GPU, else its app icon on the raised surface; a click focuses it, a drag carries it to another workspace.
import QtQuick
import Quickshell
import qs.overview
import qs.services.desktop
import qs.overview.grid.tile
import qs.services.state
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
    property alias snapped: capture.snapped

    readonly property string appId: !toplevel ? "" : toplevel.wayland ? toplevel.wayland.appId : String(toplevel.lastIpcObject?.class ?? "")
    readonly property var named: AppIcons.forClass(appId)

    // CaptureQueue's turn: one frame of the window.
    function grant() {
        capture.grant();
    }

    function finish() {
        capture.finish();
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
        cover.jump();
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

    TileCapture {
        id: capture

        anchors.fill: parent
        toplevel: tile.toplevel
        capturing: tile.capturing
        onTurnEnded: {
            if (tile.queue)
                tile.queue.done(tile);
        }
    }

    TileCover {
        id: cover

        anchors.fill: parent
        snapped: tile.snapped
        icon: tile.named.icon
    }

    TileInput {
        anchors.fill: parent
        tile: tile
    }
}
