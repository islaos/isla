// The 12 px knob of a Scrubber, with a halo that parts it from the track.
import QtQuick
import qs.services.state

Item {
    id: knob

    property bool lifted: false
    property bool dragging: false
    property color halo: Theme.sheet

    anchors.leftMargin: -6
    anchors.verticalCenter: parent.verticalCenter
    width: 12
    height: 12
    scale: !lifted ? 0 : dragging ? 1.17 : 1

    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 8
        color: knob.halo
    }

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: Theme.ink
    }
}
