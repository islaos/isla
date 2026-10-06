// The Agenda card's head: the raised day tile (weekday in danger, the day number) beside the date and today's summary.
import QtQuick
import qs.glances.parts
import qs.services.state
import "agenda.js" as Agenda

Item {
    id: head

    property date date
    property string line

    width: parent ? parent.width : 0
    implicitHeight: 50

    Rectangle {
        id: tile

        x: 4
        width: 46
        height: 50
        radius: 14
        color: Theme.raised

        Column {
            anchors.centerIn: parent

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 10.5
                bold: true
                font.letterSpacing: 0.5
                color: Theme.danger
                text: Agenda.dayShort(head.date)
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 24
                verticalAlignment: Text.AlignVCenter
                size: 22
                bold: true
                text: head.date.getDate()
            }
        }
    }

    Column {
        x: tile.x + tile.width + 12
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - 4
        spacing: 3

        Label {
            width: parent.width
            size: 17
            bold: true
            elide: Text.ElideRight
            text: Agenda.longDate(head.date)
        }
        Label {
            width: parent.width
            size: 13
            color: Theme.inkDim
            elide: Text.ElideRight
            text: head.line
        }
    }
}
