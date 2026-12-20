// The red microphone badge at a picture's bottom right, cut out of the surface under it.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: badge

    // The surface under the badge.
    property color cutout: Theme.sheet

    width: 20
    height: 20
    radius: 10
    color: cutout

    Rectangle {
        anchors.centerIn: parent
        width: 16
        height: 16
        radius: 8
        color: Theme.danger

        Glyph {
            anchors.centerIn: parent
            size: 10
            color: Theme.inkOnDanger
            text: CallStyle.microphoneOff
        }
    }
}
