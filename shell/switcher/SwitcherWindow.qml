// The window switcher's overlay on one monitor: a layer surface over the scrim with the card, holding the keyboard while it is up.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services.island
import qs.services.modal
import qs.services.state
import qs.ui.motion

// A surface sized to the card and its shadow, with no anchors, so
// Hyprland centres it on its monitor, in the overlay layer above the
// island and the scrim (isla-scrim, top layer), which dims the monitor
// through a ScrimHold. Only the card takes the pointer. While up, a focus
// grab hands it the keyboard: Exclusive focus would send every click on
// the monitor to this surface and leave the scrim deaf, while the grab
// ends on a click anywhere else, which cancels. Tab, Shift+Tab, the
// arrows, Enter, Esc and Alt's release work here too (whatever Hyprland's
// binds do not take first), and the keyboard leaving it cancels.
PanelWindow {
    id: win

    required property ShellScreen modelData
    // Empty once the monitor is gone and this window is being torn down.
    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool here: screenName !== "" && Switcher.screen === screenName
    readonly property bool up: Switcher.shown && here
    // Room for the card's shadow (blur 80, 24 down) on every side.
    readonly property int margin: 112

    screen: modelData
    implicitWidth: Math.min(modelData ? modelData.width : 0, Math.ceil(Theme.ui * (card.width + 2 * margin)))
    implicitHeight: Math.min(modelData ? modelData.height : 0, Math.ceil(Theme.ui * (card.height + 2 * margin)))
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: motion.visible
    // Faded out: the switcher drops its list (Switcher.hidden). While
    // mapped a card waits to take the keyboard (Modal.mapOverlay).
    onVisibleChanged: {
        Modal.mapOverlay(win, visible);
        if (!visible && here)
            Switcher.hidden();
    }
    Component.onDestruction: Modal.mapOverlay(win, false)
    mask: Region {
        item: win.up ? card : null
    }

    WlrLayershell.namespace: "isla-switcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: up ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // For the dev frame timing (isladevframes).
    readonly property QtObject frames: stage.Window.window
    onFramesChanged: if (screenName !== "")
        Switcher.register(screenName, frames)

    HyprlandFocusGrab {
        windows: [win]
        active: win.up
        onCleared: Switcher.cancel()
    }

    OverlayMotion {
        id: motion

        shown: win.up
        window: win.frames
    }

    ScrimHold {
        active: win.up
        screen: win.screenName
        // A click on the scrim ends the focus grab, which cancels.
        catches: false
    }

    // Everything at the interface size, scaled as one.
    Item {
        id: stage

        width: win.width / Theme.ui
        height: win.height / Theme.ui
        scale: Theme.ui
        transformOrigin: Item.TopLeft

        SwitcherCard {
            id: card

            anchors.centerIn: parent
            here: win.here
            capturing: motion.visible
            scale: motion.scale
            opacity: motion.opacity
        }

        SwitcherKeys {
            up: win.up
        }
    }
}
