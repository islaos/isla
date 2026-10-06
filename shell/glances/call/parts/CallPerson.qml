// One person in the call card's grid: a 48 px picture ringed in its group's color, the green talking halo, the name.
import QtQuick
import qs.apps.slack.calls
import qs.services.state

// Mock .x-call-person: the picture (CallAvatar, initials until it loads)
// with a 3 px ring in the people group's raised color, gap 8, the first
// name 12.5 dim, in ink while speaking; a speaker's success halo grows
// 7 px past the ring and fades, 1.2 s a cycle (still under reduced motion).
Item {
    id: cell

    property var person: null
    property bool speaking: false
    property real halo: 0

    // The 3 px ring overhangs the 48 px picture's slot. The name's line box
    // is fixed at 18 so the grid is the mock's 100 (padding 14 and 12).
    implicitHeight: 48 + 8 + 18

    NumberAnimation on halo {
        running: cell.speaking && cell.visible && !Theme.reducedMotion
        from: 0
        to: 1
        duration: 1200
        loops: Animation.Infinite
        easing.type: Easing.OutCubic
    }

    Rectangle {
        id: ring

        anchors.horizontalCenter: parent.horizontalCenter
        y: -3
        width: 54
        height: 54
        radius: 27
        color: Theme.raised

        Rectangle {
            anchors.centerIn: parent
            visible: cell.speaking
            width: parent.width + 14 * cell.halo
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 7 * cell.halo
            border.color: Qt.alpha(Theme.successFill, 0.5 * (1 - cell.halo))
        }

        CallAvatar {
            anchors.centerIn: parent
            person: cell.person
            size: 48
        }
    }

    Text {
        id: name

        anchors.top: ring.bottom
        anchors.topMargin: 5
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: cell.person ? (cell.person.me ? "You" : cell.person.name.trim().split(/\s+/)[0]) : ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: cell.speaking ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }
}
