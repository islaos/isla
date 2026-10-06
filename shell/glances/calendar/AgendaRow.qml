// One event in the Agenda card: time, calendar colour bar, title, where (or how soon), and Entrar on the next meeting.
import QtQuick
import qs.glances.parts
import qs.services.calendar
import qs.services.state
import qs.ui
import "agenda.js" as Agenda

// Mock .x-cal-r: 40 tall, padding 0 6 0 10, 10 between parts; past
// events at 42 %. The next event says how soon in the accent, and a
// meeting gets the Entrar button.
Item {
    id: item

    required property var event
    property bool past: false
    property bool isNext: false
    property real now: Date.now()
    readonly property bool meet: Agenda.isMeet(event)

    width: parent ? parent.width : 0
    implicitHeight: 40
    opacity: past ? 0.42 : 1

    Label {
        id: time

        x: 10
        width: 40
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        bold: true
        tnum: true
        text: Agenda.hm(item.event.start)
    }

    Rectangle {
        id: bar

        x: time.x + time.width + 10
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: 20
        radius: 2
        color: item.event.color || Theme.accent
    }

    Label {
        x: bar.x + 14
        width: meta.x - x - 10
        anchors.verticalCenter: parent.verticalCenter
        size: 13.5
        bold: true
        elide: Text.ElideRight
        text: item.event.title
    }

    Row {
        id: meta

        anchors.right: join.visible ? join.left : parent.right
        anchors.rightMargin: join.visible ? 10 : 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Label {
            anchors.verticalCenter: parent.verticalCenter
            size: 12
            bold: true
            tnum: true
            color: Theme.accent
            text: Agenda.until(item.event, item.now)
            visible: item.isNext
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            color: Theme.inkDim
            text: String.fromCodePoint(item.meet ? 0xF0BDC : 0xF07D9)
            visible: item.meet || !!item.event.location
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            size: 12
            color: Theme.inkDim
            text: item.event.location || ""
            visible: !item.meet && text !== ""
        }
    }

    PillButton {
        id: join

        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        size: "sm"
        accent: true
        glyph: String.fromCodePoint(0xF0567)
        text: "Entrar"
        visible: item.isNext && item.meet
        onClicked: Calendar.join(item.event.id)
    }
}
