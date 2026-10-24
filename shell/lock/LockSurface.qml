// The lock on one screen: the blurred wallpaper and the lock card hanging from the top centre like the island, scaled by the island's interface size.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services.lock
import qs.services.state

// The surface is opaque black under everything, so no frame of the
// desktop can show through while the backdrop loads. The card takes the
// keyboard only on the screen the compositor focuses: each surface has
// its own field, and only the focused one gets keys.
WlSessionLockSurface {
    id: surface

    required property var session
    readonly property string screenName: screen?.name ?? ""
    // The Qt Quick window under the surface (the surface itself is a
    // proxy), whose frameSwapped the dev frame counts follow.
    readonly property QtObject quickWindow: backdrop.Window.window

    color: "black"

    Component.onCompleted: session.register(surface)
    Component.onDestruction: session.unregister(surface)

    Backdrop {
        id: backdrop

        anchors.fill: parent
        screenName: surface.screenName
        source: LockWallpaper.pathFor(surface.screenName)
    }

    // The island's interface size scales the card as IslaWindow scales the
    // island: the card lays out in 100% pixels.
    Item {
        width: surface.width / Theme.ui
        height: surface.height / Theme.ui
        scale: Theme.ui
        transformOrigin: Item.TopLeft

        LockCard {
            anchors.horizontalCenter: parent.horizontalCenter
            session: surface.session
        }
    }
}
