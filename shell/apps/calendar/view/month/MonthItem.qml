// One 15 px item in a month cell: an all-day tinted bar, or a dot, HH:MM and the title.
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state
import "../../core/dates.js" as Dates

Rectangle {
    id: item

    required property var event
    required property date now
    property bool selected: false

    readonly property bool past: !event.allDay && event.end <= now

    // The app's view state, for the right click menu.
    property var view: null

    signal clicked

    // 15, taller when the text size grows.
    height: Math.max(15, title.implicitHeight)
    radius: 5
    clip: true
    color: event.allDay ? Theme.mix(Theme.sheet, Qt.color(event.color), 0.3) : selected || mouse.containsMouse ? Theme.fillHover : "transparent"
    border.width: selected ? 1 : 0
    border.color: Theme.border

    Rectangle {
        width: 2
        height: parent.height
        visible: item.event.allDay
        color: item.event.color
    }

    Row {
        x: item.event.allDay ? 6 : 4
        width: parent.width - x - 4
        height: parent.height
        spacing: 4

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: !item.event.allDay
            width: 6
            height: 6
            radius: 3
            color: item.event.invite ? "transparent" : item.event.color
            border.width: item.event.invite ? 1.5 : 0
            border.color: item.event.color
        }
        Text {
            id: time

            anchors.verticalCenter: parent.verticalCenter
            visible: !item.event.allDay
            text: Dates.hm(item.event.start)
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Text {
            id: title

            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - (item.event.allDay ? 0 : 10 + time.width + 8)
            text: item.event.title
            elide: Text.ElideRight
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: item.past ? Theme.inkDim : Theme.ink
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: item.clicked()
    }

    EventMenuArea {
        view: item.view
        event: item.event
        enabled: item.view !== null
    }
}
