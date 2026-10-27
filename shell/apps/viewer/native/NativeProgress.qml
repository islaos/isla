// Isla.Viewer's ViewProgress with the seek bar's played part and knob anchored to it, so both follow the play position moved per frame in C++ with no binding per frame: one of the files importing Isla.Viewer, compiled by URL in ViewerKit.
import QtQuick
import Isla.Viewer

// Fills the seek bar's track; `video` is the ViewVideo. The played part
// runs from the track's left to the position, the knob is centred on it.
Item {
    id: bar

    property alias video: progress.video
    property color fillColor
    property real knobSize: 16

    ViewProgress {
        id: progress

        track: bar
        height: bar.height
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: progress.horizontalCenter
        height: parent.height
        radius: height / 2
        color: bar.fillColor
    }
    Rectangle {
        anchors.horizontalCenter: progress.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: bar.knobSize
        height: bar.knobSize
        radius: bar.knobSize / 2
        color: bar.fillColor
    }
}
