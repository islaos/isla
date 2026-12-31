pragma ComponentBehavior: Bound

// The week's all-day band: spans across the days in 22 px lanes, under an "all day" gutter, a line below.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.kit
import qs.services.state
import "week-layout.js" as Layout

Item {
    id: band

    required property var view
    required property var days
    required property real columnWidth

    readonly property var spans: CalendarStore.revision >= 0 ? Layout.band(days, d => CalendarStore.eventsOn(d).filter(x => x.allDay)) : []
    readonly property int laneCount: spans.reduce((n, s) => Math.max(n, s.lane + 1), 0)

    height: laneCount ? 3 + laneCount * 22 + (laneCount - 1) * 3 + 5 + 1 : 9

    Text {
        width: 36
        anchors.verticalCenter: parent.verticalCenter
        visible: band.laneCount > 0
        horizontalAlignment: Text.AlignRight
        text: qsTrId("calendar.allDayBand.allDay")
        font.family: Theme.font
        font.pointSize: Theme.pt(10.5)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    Repeater {
        model: band.spans

        Rectangle {
            id: chip

            required property var modelData
            readonly property var event: modelData.event
            readonly property bool selected: band.view.selectedId === event.id

            x: 44 + modelData.from * band.columnWidth + 2
            y: 3 + modelData.lane * 25
            width: (modelData.to - modelData.from + 1) * band.columnWidth - 4
            height: 22
            radius: 7
            color: Theme.mix(Theme.sheet, Qt.color(event.color), selected ? 0.5 : 0.3)
            border.width: selected ? 1.5 : 0
            border.color: Theme.ink
            clip: true

            Rectangle {
                width: 3
                height: parent.height
                color: chip.event.color
            }
            Text {
                x: 8
                width: parent.width - x - (mark.visible ? 20 : 6)
                anchors.verticalCenter: parent.verticalCenter
                text: chip.event.title
                elide: Text.ElideRight
                font.family: Theme.font
                font.pointSize: Theme.pt(11.5)
                color: Theme.ink
                renderType: Theme.textRendering
            }
            AccountMark {
                id: mark

                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                size: 10
                event: chip.event
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: band.view.select(chip.event.id)
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.line
    }
}
