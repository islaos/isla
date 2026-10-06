// One event row of the app's lists: time, colour bar, title and meta, account mark and, close to a meeting, Join.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.kit
import qs.services.state
import "../../core/dates.js" as Dates
import "../calendar-days.js" as Days
import "../kit/glyphs.js" as G

Rectangle {
    id: row

    required property var event
    required property date now
    property bool selected: false
    // Search rows: a date column first, the title and snippet as marked rich text, no Join, no dimming.
    property bool searchRow: false
    property string titleHtml: ""
    property string snippetHtml: ""

    readonly property var ev: event
    readonly property bool past: !ev.allDay && ev.end <= now
    readonly property bool joinable: !searchRow && !ev.allDay && !!ev.meetUrl && now < ev.end && ev.start - now <= 600000

    signal clicked

    // 46 (all day 36), taller when the text size grows.
    height: Math.max(ev.allDay ? 36 : 46, textColumn.implicitHeight + 6, timeColumn.implicitHeight + 8)
    radius: 14
    color: selected ? Theme.fillHover : mouse.containsMouse ? Theme.fill : "transparent"
    border.width: ev.invite ? 1 : 0
    border.color: Qt.alpha(Theme.accent, 0.42)
    opacity: past && !searchRow ? 0.45 : 1

    ClockWidth {
        id: clock
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }

    Row {
        id: lead

        x: 10
        height: parent.height
        spacing: 10

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: 46
            visible: row.searchRow
            spacing: 2

            Text {
                text: Days.dayName(row.ev.start.getDay()) + " " + row.ev.start.getDate()
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                text: Days.monthName(row.ev.start.getMonth(), true) + (row.ev.start.getFullYear() !== row.now.getFullYear() ? " " + row.ev.start.getFullYear() : "")
                font.family: Theme.font
                font.pointSize: Theme.pt(11.5)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
        Column {
            id: timeColumn

            anchors.verticalCenter: parent.verticalCenter
            width: clock.column
            spacing: 2

            Text {
                text: row.ev.allDay ? "all day" : Dates.hm(row.ev.start)
                font.family: Theme.font
                font.pointSize: Theme.pt(row.ev.allDay ? 11.5 : 13.5)
                font.weight: row.ev.allDay || row.searchRow ? Font.Normal : Font.Bold
                color: row.ev.allDay ? Theme.inkFaint : row.searchRow ? Theme.inkDim : Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                visible: !row.ev.allDay
                text: Dates.dur(Days.lengthMin(row.ev))
                font.family: Theme.font
                font.pointSize: Theme.pt(11.5)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: row.height - 16
            radius: 2
            color: row.ev.invite ? "transparent" : row.ev.color
            border.width: row.ev.invite ? 1.5 : 0
            border.color: row.ev.color
        }
    }

    Column {
        id: textColumn

        anchors.left: lead.right
        anchors.leftMargin: 10
        anchors.right: trail.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: row.titleHtml !== "" ? row.titleHtml : row.ev.title
            textFormat: row.titleHtml !== "" ? Text.RichText : Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            font.strikeout: row.ev.response === "declined"
            color: row.ev.response === "declined" ? Theme.inkDim : Theme.ink
            renderType: Theme.textRendering
        }
        RowMeta {
            width: parent.width
            visible: !row.ev.allDay && row.snippetHtml === ""
            event: row.ev
            now: row.now
        }
        Text {
            width: parent.width
            visible: row.snippetHtml !== ""
            text: row.snippetHtml
            textFormat: Text.RichText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: trail

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        AccountMark {
            anchors.verticalCenter: parent.verticalCenter
            event: row.ev
        }
        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.joinable
            small: true
            accent: true
            glyph: G.video
            text: "Join"
            pulse: row.joinable && row.ev.start > row.now
            onClicked: CalendarStore.join(row.ev.id)
        }
    }
}
