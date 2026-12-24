// The floating camera: a window of its own, apart from the island, that Hyprland floats, pins to every workspace, moves and resizes (modules/hyprland.lua's rule on its title).
import QtQuick
import Quickshell
import qs.services.camera
import "../services/camera/frame.js" as Rules

// A toplevel and not a layer: the compositor does the dragging, across
// monitors and with the user's own Super+drag, with no lag behind the
// pointer. The window is exactly the frame; what is outside a round frame
// is transparent. Closing it (its button, or the compositor's close) turns
// the camera off.
FloatingWindow {
    id: win

    readonly property var settings: FloatingCamera.settings
    readonly property real frameRadius: Rules.radius(settings.shape, settings.corners, width, height)

    title: "Isla camera" // i18n: not text
    color: "transparent"
    implicitWidth: placer.wanted.width
    implicitHeight: placer.wanted.height
    // Every shape's: one that followed the shape would reach the compositor
    // after the new size, which it would then clamp to the old one.
    minimumSize: Qt.size(120, 120)
    onVisibleChanged: {
        if (!visible)
            FloatingCamera.hide();
    }

    CameraPlacer {
        id: placer

        title: win.title
        size: Qt.size(win.width, win.height)
    }

    Item {
        anchors.fill: parent
        opacity: placer.settled ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        // On the frame, buttons included: a button's own MouseArea takes
        // the hover from the pointer's under it, never from this parent.
        HoverHandler {
            id: hover
        }

        CameraPicture {
            id: picture

            anchors.fill: parent
            radius: win.frameRadius
        }

        CameraPointer {
            id: pointer

            anchors.fill: parent
            window: win
            radius: win.frameRadius
            picture: picture.placed
            onReturned: placer.remember()
        }

        CameraControls {
            anchors.fill: parent
            frameRadius: win.frameRadius
            shown: hover.hovered && Rules.depth(hover.point.position.x, hover.point.position.y, width, height, win.frameRadius) >= 0
        }
    }
}
