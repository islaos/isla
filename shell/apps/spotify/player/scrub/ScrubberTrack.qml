// The capsule of a Scrubber: a 4 px track (6 px when lifted) and its fill, anchored to the clock's edge or to the value.
import QtQuick
import qs.services.state

Rectangle {
    id: track

    property bool lifted: false
    property bool following: false
    property bool enabledInput: true
    property real shownValue: 0
    // The clock's fill edge, once there is one.
    property Item fillEdge: null

    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    height: lifted ? 6 : 4
    radius: height / 2
    color: Qt.alpha(Theme.ink, 0.18)
    clip: true

    Behavior on height {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    // The fill's edge when not following the clock.
    Item {
        id: valueEdge

        width: track.following ? 0 : track.width * track.shownValue
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: track.following ? track.fillEdge.right : valueEdge.right
        height: parent.height
        radius: parent.radius
        color: track.enabledInput ? Theme.ink : Theme.inkFaint
    }
}
