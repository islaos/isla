// The workspace overview's overlay on one monitor: a layer surface over the scrim with the card, holding the keyboard while it is up.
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
// Hyprland in the overlay layer above the island and the scrim, mapped
// only while it shows or fades. Only the card takes the pointer; a focus
// grab hands it the keyboard, and a click anywhere else ends the grab,
// which closes it.
PanelWindow {
    id: win

    required property ShellScreen modelData
    // Empty once the monitor is gone and this window is being torn down.
    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool here: screenName !== "" && Overview.screen === screenName
    readonly property bool up: Overview.shown && here
    // Room for the card's shadow (blur 80, 24 down) on every side.
    readonly property int margin: 112

    screen: modelData
    implicitWidth: Math.min(modelData ? modelData.width : 0, Math.ceil(Theme.ui * (card.width + 2 * margin)))
    implicitHeight: Math.min(modelData ? modelData.height : 0, Math.ceil(Theme.ui * (card.height + 2 * margin)))
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: motion.visible
    // Faded out: the overview drops its grid (Overview.hidden). While
    // mapped a card waits to take the keyboard (Modal.mapOverlay).
    onVisibleChanged: {
        Modal.mapOverlay(win, visible);
        if (!visible && here)
            Overview.hidden();
    }
    Component.onDestruction: Modal.mapOverlay(win, false)
    mask: Region {
        item: win.up ? card : null
    }

    WlrLayershell.namespace: "isla-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: up ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // For the dev frame timing (isladevframes).
    readonly property QtObject frames: stage.Window.window
    onFramesChanged: if (screenName !== "")
        Overview.register(screenName, frames)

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
            // Only the overview's monitor builds the grid.
            monitors: win.here ? Overview.monitors : []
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
