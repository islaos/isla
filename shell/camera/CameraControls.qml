// The floating camera's controls, a small pill of the island over the picture's bottom while the pointer is on it, and the words for no picture.
import QtQuick
import qs.services.camera
import qs.services.state
import "../services/camera/frame.js" as Rules

// The pill is opaque theme surface, so it reads over any picture. It holds
// as many buttons as fit inside the frame's curve: mirror goes first, then
// the next shape; settings and close stay. Tab reaches them without a
// pointer.
Item {
    id: controls

    property bool shown: false
    property real frameRadius: 0

    readonly property real inset: Math.round(Math.max(8, Math.min(16, Math.min(width, height) * 0.07)))
    readonly property int room: fits(4) ? 4 : fits(3) ? 3 : 2

    // Whether a pill of `count` buttons sits inside the frame: the middle
    // of its round end is its own radius, and a margin, within the edge.
    function fits(count) {
        const wide = 30 * count + 6;
        const end = (width - wide) / 2 + 18;
        return wide <= width - 2 * inset && Rules.depth(end, height - inset - 18, width, height, frameRadius) >= 21;
    }

    CameraNotice {
        anchors.fill: parent
        clearance: pill.wanted ? controls.inset + pill.height : 0
    }

    CameraPill {
        id: pill

        anchors.horizontalCenter: parent.horizontalCenter
        y: controls.height - controls.inset - height
        room: controls.room
        wanted: controls.shown || focused
    }
}
