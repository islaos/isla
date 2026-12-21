// The live session's welcome on one monitor: Isla's own card over a scrim, asking Install islaOS or Try islaOS as the session starts.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services.island
import qs.services.state
import qs.ui.motion

// As the polkit dialog (PolkitWindow): a surface sized to the card and its
// shadow, with no anchors, so Hyprland centres it, in the overlay layer.
// It shows on the first monitor and takes the keyboard while up: Enter acts
// on the focused button (Install to begin with), Left, Right and Tab move
// between the two, Esc tries. The scrim dims every monitor and catches no
// click, so the choice is never made by accident.
PanelWindow {
    id: win

    required property ShellScreen modelData
    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool here: modelData !== null && modelData === Quickshell.screens[0]
    readonly property bool up: Live.welcoming && here
    // Room for the card's shadow (blur 80, 24 down) on every side.
    readonly property int margin: 112

    screen: modelData
    implicitWidth: Math.min(modelData ? modelData.width : 0, Math.ceil(Theme.ui * (card.width + 2 * margin)))
    implicitHeight: Math.min(modelData ? modelData.height : 0, Math.ceil(Theme.ui * (card.height + 2 * margin)))
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: motion.visible
    mask: Region {
        item: win.up ? card : null
    }

    WlrLayershell.namespace: "isla-live-welcome"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: up ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    OverlayMotion {
        id: motion

        shown: win.up
        window: stage.Window.window
    }

    ScrimHold {
        active: Live.welcoming && win.screenName !== ""
        screen: win.screenName
        catches: false
    }

    Item {
        id: stage

        width: win.width / Theme.ui
        height: win.height / Theme.ui
        scale: Theme.ui
        transformOrigin: Item.TopLeft

        LiveCard {
            id: card

            anchors.centerIn: parent
            up: win.up
            scale: motion.scale
            opacity: motion.opacity
        }
    }
}
