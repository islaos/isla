// The greeter on one screen: the backdrop and the sign-in card floating at the centre, scaled by the island's interface size.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.lock
import qs.services.state

// A layer surface over the whole screen with the keyboard (greeter
// Hyprland has no other client). Opaque black under the backdrop, so no
// frame shows the compositor's own ground while the picture loads.
PanelWindow {
    id: surface

    color: Theme.sheet
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "isla-greeter"
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // The picture modules/greeter blurred ahead of time, if it has one.
    Backdrop {
        anchors.fill: parent
        screenName: surface.screen?.name ?? ""
        baked: Quickshell.env("ISLA_GREETER_BACKDROP") ?? "" // i18n: not text
    }

    Item {
        width: surface.width / Theme.ui
        height: surface.height / Theme.ui
        scale: Theme.ui
        transformOrigin: Item.TopLeft

        GreeterCard {
            anchors.centerIn: parent
            onPowerRequested: button => menu.openAt(button)
        }

        GreeterMenu {
            id: menu
        }
    }
}
