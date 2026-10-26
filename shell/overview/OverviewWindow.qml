// The workspace overview's overlay on one monitor: a layer surface kept mapped and sized to the card, raised over the scrim while the card shows, holding the keyboard while it is up.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services.island
import qs.services.modal
import qs.services.state
import qs.ui.motion

// The window switcher's overlay (shell/switcher/SwitcherWindow), for the
// overview: a surface sized to the card and its shadow, centred by
// Hyprland. A layer surface's window is made anew each time it maps
// (Quickshell), which costs a render thread, a GPU context and a
// configure from the compositor: about 20 ms before its first frame. So
// this one stays mapped from the start, sized to the card as it would
// open (OverviewCard lays it out before it is built), empty and on the
// background layer while closed: nothing in it draws, takes the pointer
// or the keyboard. Opening raises it to the overlay layer above the
// island and the scrim, and its first frame is the motion's first.
// While it shows only the card takes the pointer; a focus grab hands it
// the keyboard, and a click anywhere else ends the grab, which closes it.
PanelWindow {
    id: win

    required property ShellScreen modelData
    // Empty once the monitor is gone and this window is being torn down.
    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool here: screenName !== "" && Overview.screen === screenName
    readonly property bool up: Overview.shown && here
    // Showing or fading out.
    readonly property bool active: motion.visible
    // Room for the card's shadow (blur 80, 24 down) on every side.
    readonly property int margin: 112

    screen: modelData
    implicitWidth: Math.max(1, Math.min(modelData ? modelData.width : 0, Math.ceil(Theme.ui * (card.width + 2 * margin))))
    implicitHeight: Math.max(1, Math.min(modelData ? modelData.height : 0, Math.ceil(Theme.ui * (card.height + 2 * margin))))
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    // Faded out: the overview drops its grid (Overview.hidden). While it
    // shows or fades a card waits to take the keyboard (Modal.mapOverlay).
    onActiveChanged: {
        Modal.mapOverlay(win, active);
        if (!active) {
            drawn = false;
            if (here)
                Overview.hidden();
        }
    }
    Component.onDestruction: Modal.mapOverlay(win, false)
    mask: Region {
        item: win.up ? card : null
    }

    WlrLayershell.namespace: "isla-overview"
    WlrLayershell.layer: active ? WlrLayer.Overlay : WlrLayer.Background
    WlrLayershell.keyboardFocus: up ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // Its QQuickWindow: the motion's frames, and the dev frame timing
    // (isladevframes).
    readonly property QtObject frames: stage.Window.window
    onFramesChanged: if (screenName !== "")
        Overview.register(screenName, frames)

    // The open's first frame is out. The grid is laid out only then, so
    // that frame carries the motion alone and comes within a frame of the
    // key; its cells are made a few per frame after it (OverviewCard
    // .buildMore), while the card is still all but transparent. A cell due
    // while nothing moves (a workspace made while it shows) is made at
    // once, and its drawing brings the frame that makes the next.
    property bool drawn: false
    // The grid, once built here, stays between opens, hidden and with
    // nothing capturing (OverviewCard.capturing is off while closed): the
    // next open shows it from its first frame and builds nothing, and a
    // workspace or monitor coming or going makes or drops its own cells.
    property bool kept: false

    Connections {
        target: win.frames
        enabled: win.up && (!win.drawn || card.building)

        // The first swap lays the grid out; the turn queued as it starts
        // building (below) makes the first cells, and each swap after it
        // a few more.
        function onFrameSwapped() {
            if (!win.drawn) {
                win.drawn = true;
                win.kept = true;
                return;
            }
            card.buildMore();
        }
    }

    Connections {
        target: card

        function onBuildingChanged() {
            if (card.building && win.drawn)
                Qt.callLater(card.buildMore);
        }
    }

    HyprlandFocusGrab {
        windows: [win]
        active: win.up
        onCleared: Overview.close()
    }

    OverlayMotion {
        id: motion

        shown: win.up
        window: win.frames
    }

    ScrimHold {
        active: win.up
        screen: win.screenName
        // A click on the scrim ends the focus grab, which closes it.
        catches: false
    }

    // Everything at the interface size, scaled as one.
    Item {
        id: stage

        width: win.width / Theme.ui
        height: win.height / Theme.ui
        scale: Theme.ui
        transformOrigin: Item.TopLeft

        OverviewCard {
            id: card

            anchors.centerIn: parent
            // Every monitor's card is laid out; a monitor's grid is built
            // after the first frame of its first open there, and kept.
            arranged: Overview.arranged
            monitors: win.kept ? Overview.arranged : []
            capturing: motion.visible
            up: win.up
            settled: motion.settled
            // The card's height on this monitor, 48 clear above and below.
            room: (win.modelData ? win.modelData.height / Theme.ui : 1080) - 96
            scale: motion.scale
            opacity: motion.opacity
        }

        OverviewKeys {
            up: win.up
        }
    }
}
