// A tall meeting row's title line (mock .cl-title): the title 14.5 bold, elided, then the account mark 7 px further.
import QtQuick
import qs.glances.calendar.widgets

Row {
    id: line

    property var event: null

    spacing: 7

    CalText {
        width: Math.min(implicitWidth, line.width - (mark.visible ? mark.implicitWidth + line.spacing : 0))
        size: 14.5
        bold: true
        elide: Text.ElideRight
        text: line.event ? line.event.title : ""
    }
    AccountMark {
        id: mark

        anchors.verticalCenter: parent.verticalCenter
        event: line.event
    }
}
