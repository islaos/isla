// One file in Isla Viewer's folder strip: its Isla Files thumbnail (96 x 64, radius 14, cropped to fill), a play badge on a video, the accent ring on the current one, lighter under the pointer.
import QtQuick
import qs.apps.files.widgets
import qs.services.state
import qs.ui
import qs.ui.motion
import "../media.js" as Media

// The thumbnail is Isla Files' (FileThumb), never a decode of the file in
// the island: the isla-files core makes it, a picture with the Rust
// `image` crate in its own process (out of the island, size capped, but
// not sandboxed), a video in bubblewrap through ffmpeg. The current file:
// a 2 px accent ring outside a 2 px gap of the strip's `raised`. A
// video's badge 18 tall, radius 9, white on 66% black, the play glyph 11
// (its length is not known without probing it). A click opens the file.
Item {
    id: thumb

    required property var modelData
    required property int index
    property bool current: false

    signal picked(int index)

    width: 96
    height: 64

    Accessible.role: Accessible.Button
    Accessible.name: modelData.name
    Accessible.selected: current
    Accessible.onPressAction: thumb.picked(thumb.index)

    Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        radius: 18
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: thumb.current
        antialiasing: true
    }
    FileThumb {
        anchors.fill: parent
        entry: thumb.modelData
        size: "large"
        radius: 14
    }
    HoverFill {
        radius: 14
        color: Qt.rgba(1, 1, 1, 0.16)
        on: mouse.hot && !thumb.current
    }
    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 4
        visible: Media.isVideo(thumb.modelData)
        width: 18
        height: 18
        radius: 9
        color: Qt.rgba(0, 0, 0, 0.66)

        Glyph {
            anchors.centerIn: parent
            size: 11
            color: "#ffffff"
            text: Theme.glyph.play
        }
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: thumb.picked(thumb.index)
    }
}
