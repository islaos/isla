// One timed event in the week grid: calendar colour at 28% over black with a 3 px bar; invite outlined, focus striped, past faded.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.kit
import qs.services.state
import "../../core/dates.js" as Dates

Rectangle {
    id: block

    required property var event
    required property int lanes
    required property date now
    property bool selected: false
    property bool cursor: false

    // A block under 110 px (a crowded lane, or the week squeezed by the
    // open detail pane) gives its line to the title and drops the time.
    readonly property bool narrow: width < 110
    // Under 26 px high: one line, "09:30 Title".
    readonly property bool oneLine: height < 26
    // The time line from 36 px high (51 when narrow, so two title lines fit too).
    readonly property bool showTime: height >= (narrow ? 51 : 36)
    // Title lines that fit (15 px lines, 4 px padding, 14 for the time line).
    readonly property int fit: Math.max(1, Math.floor((height - 8 - (showTime ? 14 : 0)) / 15))
    readonly property real focusTint: event.focus ? 0.14 : 0.28

    // The kit's tile press: sinks to 0.97 under the pointer, 140 ms OutCubic.
    scale: mouse.pressed ? 0.97 : 1
    Behavior on scale {
        NumberAnimation {
            duration: 140
            easing.type: Easing.OutCubic
        }
    }

    Accessible.role: Accessible.Button
    Accessible.name: event.title + ", " + Dates.hm(event.start)

    // The app's view state, for the right click menu.
    property var view: null

    signal clicked

    radius: 8
    clip: true
    z: selected || cursor ? 2 : 0
    opacity: event.end <= now && !selected ? 0.5 : 1
    color: event.invite || (event.free && !selected) ? Theme.sheet : Theme.mix(Theme.sheet, Qt.color(event.color), selected ? 0.52 : mouse.containsMouse ? 0.38 : focusTint)
    border.width: event.invite ? 1.5 : selected ? 1.5 : cursor ? 2 : 0
    border.color: event.invite ? event.color : selected ? Theme.ink : Theme.accent

    BlockPattern {
        event: block.event
        radius: block.radius
        plain: !block.selected && !block.event.invite
    }

    Rectangle {
        width: 3
        height: parent.height
        visible: !block.event.invite
        color: block.event.color
    }

    Column {
        x: 9
        y: block.oneLine ? (block.height - titleText.height) / 2 : 4
        width: block.width - x - (mark.visible ? 15 : 4)
        spacing: 0

        Text {
            id: titleText

            width: parent.width
            text: block.oneLine && !block.narrow && !block.event.allDay ? Dates.hm(block.event.start) + " " + block.event.title : block.event.title
            wrapMode: block.oneLine ? Text.NoWrap : Text.WrapAtWordBoundaryOrAnywhere
            maximumLineCount: block.oneLine ? 1 : block.fit
            elide: Text.ElideRight
            lineHeight: 15
            lineHeightMode: Text.FixedHeight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.DemiBold
            font.strikeout: block.event.response === "declined"
            color: block.event.response === "declined" ? Theme.inkDim : Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            visible: block.showTime && !block.oneLine
            text: Dates.hm(block.event.start)
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    AccountMark {
        id: mark

        anchors.right: parent.right
        anchors.rightMargin: 3
        y: 3
        size: 10
        color: Theme.inkDim
        visible: CalendarStore.connected.length >= 2 && !block.narrow && !block.oneLine
        event: block.event
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: block.clicked()
    }

    EventMenuArea {
        view: block.view
        event: block.event
        enabled: block.view !== null
    }
}
