// The polkit dialog's overlay on one monitor: every monitor dims behind it, and the one it shows on holds the dialog and the keyboard.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services.island
import qs.services.polkit
import qs.services.modal
import qs.services.nixos
import qs.services.state
import qs.ui.motion

// As the window switcher's (SwitcherWindow): a surface sized to the card
// and its shadow, with no anchors, so Hyprland centres it on its monitor,
// in the overlay layer above the island and the scrim. Never inside the
// island: nothing an app draws there can pass for it. While up, a focus
// grab hands it the keyboard, and any click outside the card (the scrim on
// any monitor, which every one of these windows holds) ends the grab,
// which cancels the request. Hyprland's session lock covers the overlay
// layer and takes the keyboard, so it never shows over a lock screen.
PanelWindow {
    id: win

    required property ShellScreen modelData
    // Empty once the monitor is gone and this window is being torn down.
    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool here: screenName !== "" && Polkit.screen === screenName
    readonly property bool up: Polkit.shown && here
    // It takes the keyboard once the switcher or the overview has
    // unmapped: Hyprland gives the keys to a window as a layer holding the
    // pointer unmaps, which would leave the dialog's grab without them
    // (Modal).
    readonly property bool keys: up && !Modal.overlayMapped
    // Room for the card's shadow (blur 80, 24 down) on every side.
    readonly property int margin: 112

    screen: modelData
    implicitWidth: Math.min(modelData ? modelData.width : 0, Math.ceil(Theme.ui * (card.width + 2 * margin)))
    implicitHeight: Math.min(modelData ? modelData.height : 0, Math.ceil(Theme.ui * (card.height + 2 * margin)))
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: motion.visible
    onVisibleChanged: Polkit.mapDialog(visible)
    Component.onDestruction: if (visible)
        Polkit.mapDialog(false)
    mask: Region {
        item: win.up ? card : null
    }

    WlrLayershell.namespace: "isla-polkit"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: keys ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // For the dev frame timing (isladevframes).
    readonly property QtObject frames: stage.Window.window
    onFramesChanged: if (screenName !== "")
        Polkit.register(screenName, frames)

    // The NixOS switch's request lets the islands in: the card that waits
    // for this password (its log, the pill) stays usable without ending
    // the grab, which would cancel the request; the island takes neither
    // the grab nor the keyboard meanwhile (DeckFocus, IslaWindow).
    HyprlandFocusGrab {
        windows: NixSwitch.asking ? [win].concat(Object.values(Polkit.islands)) : [win]
        active: win.keys
        onCleared: Polkit.cancel()
    }

    OverlayMotion {
        id: motion

        shown: win.up
        window: win.frames
    }

    ScrimHold {
        active: Polkit.shown && win.screenName !== ""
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

        PolkitCard {
            id: card

            anchors.centerIn: parent
            up: win.up
            scale: motion.scale
            opacity: motion.opacity
        }
    }
}
