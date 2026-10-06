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

    readonly property bool split: lanes > 1
    readonly property bool tiny: height < 30
    // Title lines that fit; the start time only when 3 lines fit (the grid tells the hour).
    readonly property int fit: Math.max(1, Math.floor((height - 6) / (split ? 13 : 14)))
    readonly property bool showTime: fit >= 3 && !split
    readonly property real focusTint: event.focus ? 0.14 : 0.28

    signal clicked

    radius: 8
    clip: true
    z: selected || cursor ? 2 : 0
    opacity: event.end <= now && !selected ? 0.5 : 1
    color: event.invite ? Theme.sheet : Theme.mix(Theme.sheet, Qt.color(event.color), selected ? 0.52 : mouse.containsMouse ? 0.38 : focusTint)
    border.width: event.invite ? 1.5 : selected ? 1.5 : cursor ? 2 : 0
    border.color: event.invite ? event.color : selected ? Theme.ink : Theme.accent

    // Focus time: diagonal stripes of the calendar colour.
    Canvas {
        anchors.fill: parent
        visible: block.event.focus && !block.selected && !block.event.invite
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.strokeStyle = "" + Theme.mix(Theme.sheet, Qt.color(block.event.color), 0.24);
            ctx.lineWidth = 6;
            for (let x = -height; x < width + height; x += 12) {
                ctx.beginPath();
                ctx.moveTo(x, height);
                ctx.lineTo(x + height, 0);
                ctx.stroke();
            }
        }
    }

    Rectangle {
        width: 3
        height: parent.height
        visible: !block.event.invite
        color: block.event.color
    }

    Column {
        x: block.split ? 6 : 7
        y: block.tiny ? (block.height - titleText.height) / 2 : 3
        width: block.width - x - (block.split ? 3 : 15)
        spacing: 1

        Text {
            id: titleText

            width: parent.width
            text: block.split ? Dates.short(block.event.title) : block.event.title
            wrapMode: block.split || block.tiny ? Text.NoWrap : Text.Wrap
            maximumLineCount: block.split || block.tiny ? 1 : (block.showTime ? block.fit - 1 : block.fit)
            elide: Text.ElideRight
            lineHeight: block.split ? 13 : 14
            lineHeightMode: Text.FixedHeight
            font.family: Theme.font
            font.pointSize: Theme.pt(block.split ? 10.5 : 11.5)
            font.weight: Font.Bold
            font.strikeout: block.event.response === "declined"
            color: block.event.response === "declined" ? Theme.inkDim : Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            visible: block.showTime
            text: Dates.hm(block.event.start)
            font.family: Theme.font
            font.pointSize: Theme.pt(10.5)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    AccountMark {
        anchors.right: parent.right
        anchors.rightMargin: 3
        y: 3
        size: 10
        color: Theme.inkDim
        visible: CalendarStore.connected.length >= 2 && !(block.split && block.width < 106)
        event: block.event
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: block.clicked()
    }
}
