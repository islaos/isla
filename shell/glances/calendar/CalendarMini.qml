// The Calendar bubble's mini: the call's elapsed time, a meeting's countdown, the next start, "now", or a glyph.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.calendar
import qs.services.state
import qs.ui
import "glance.js" as Glance

// calendar-final SPEC 5.1.1 (mock .cb, gap 7), by precedence: in a call a
// green dot with a 3 px halo and the elapsed time in green; within 10 min
// of a meeting with a link until it ends, its 8 px dot and m:ss in the
// accent ("now" once started); the next start today "10:00"; a running
// event without a link, its dot and "now"; cal_check in ink dim;
// signed out, cal_account. The bubble springs to the width.
Item {
    id: mini

    readonly property var m: Glance.mini(Calendar, AgendaClock.now)

    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.verticalCenter: parent.verticalCenter
        spacing: 7

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: mini.m.glyph !== undefined
            size: 15
            color: Theme.inkDim
            text: mini.m.glyph === "account" ? CalGlyph.calAccount : CalGlyph.calCheck
        }
        Item {
            anchors.verticalCenter: parent.verticalCenter
            visible: mini.m.dot !== undefined || mini.m.call === true
            width: 8
            height: 8

            Rectangle {
                anchors.centerIn: parent
                visible: mini.m.call === true
                width: 14
                height: 14
                radius: 7
                color: Theme.successTint
            }
            Rectangle {
                anchors.fill: parent
                radius: 4
                color: mini.m.call ? Theme.success : (mini.m.dot || Theme.accent)
            }
        }
        CalText {
            anchors.verticalCenter: parent.verticalCenter
            visible: mini.m.text !== undefined
            // The bubble's own 14 px (mock .cb inherits the island's size).
            size: 14
            bold: true
            tnum: true
            color: mini.m.call ? Theme.success : Theme.accent
            text: mini.m.text || ""
        }
    }
}
