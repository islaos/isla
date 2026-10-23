// One event row of the Agenda card: time, colour bar (outlined for an invite), title, countdown, tags and glyph, account mark, and Join from T-10.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.services.calendar
import qs.services.state
import qs.ui
import "../../widgets/fmt.js" as Fmt

// 40 tall, radius 14, padding 0 6 0 10, gap 10: time 40 wide 13 bold
// tabular, bar 4 x 20, title 13.5 bold elided (struck through and dim when
// declined), meta 12 px ink dim with gap 6. Past rows at 0.42. Hover and
// open fill the row (open: square bottom, the peek continues it); the
// keyboard focus is a 1.5 px accent ring inside. `item` is the model's row.
Item {
    id: row

    property var item
    property bool focused: false
    // The time column: 40, or the locale's widest time.
    property real timeWidth: 40

    signal toggled

    readonly property var event: item.event
    readonly property bool joinable: item.soon && !item.past
    // A tag already says why the row matters; the peek carries the rest.
    readonly property string metaGlyph: {
        if (item.soon || item.invite || item.pairHead)
            return "";
        if (Fmt.isMeet(event))
            return CalGlyph.videoOutline;
        if (event.location)
            return CalGlyph.mapMarker;
        return event.focus ? CalGlyph.target : "";
    }

    implicitHeight: 40
    opacity: item.past ? 0.42 : 1

    Accessible.role: Accessible.Button
    Accessible.name: Fmt.hm(event.start) + " " + event.title
    Accessible.onPressAction: row.toggled()

    Rectangle {
        anchors.fill: parent
        radius: 14
        bottomLeftRadius: row.item.open ? 0 : 14
        bottomRightRadius: row.item.open ? 0 : 14
        // Rest: the fill at alpha 0, not "transparent" (black), so the fade
        // keeps the fill's colour.
        color: row.item.open || mouse.containsMouse ? Theme.fill : Qt.alpha(Theme.fill, 0)

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.toggled()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 6
        spacing: 10

        CalText {
            Layout.preferredWidth: row.timeWidth
            size: 13
            bold: true
            tnum: true
            text: Fmt.hm(row.event.start)
        }
        Rectangle {
            Layout.preferredWidth: 4
            Layout.preferredHeight: 20
            radius: 2
            color: row.item.invite ? "transparent" : row.event.color
            border.width: row.item.invite ? 1.5 : 0
            border.color: row.event.color
        }
        CalText {
            Layout.fillWidth: true
            size: 13.5
            bold: true
            elide: Text.ElideRight
            font.strikeout: row.item.declined
            color: row.item.declined ? Theme.inkDim : Theme.ink
            text: row.event.title
        }
        Row {
            visible: row.item.rel !== "" || row.item.invite || row.item.pairHead || row.metaGlyph !== ""
            spacing: 6

            CalText {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.item.rel !== ""
                size: 12
                bold: true
                tnum: true
                color: Theme.accent
                text: row.item.rel
            }
            Tag {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.item.invite
                text: "invite"
            }
            Tag {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.item.pairHead
                text: "overlap"
                tone: Theme.danger
                lineAlpha: 0.4
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.metaGlyph !== ""
                size: 14
                color: Theme.inkDim
                text: row.metaGlyph
            }
        }
        AccountMark {
            Layout.rightMargin: 4
            event: row.event
            strong: row.item.cross
        }
        CalButton {
            visible: row.joinable
            Layout.leftMargin: 2
            size: "sm"
            look: "accent"
            glyph: CalGlyph.video
            text: "Join"
            pulse: row.event.start.getTime() > AgendaClock.now
            onClicked: Calendar.join(row.event.id)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: row.focused
        radius: 14
        bottomLeftRadius: row.item.open ? 0 : 14
        bottomRightRadius: row.item.open ? 0 : 14
        color: "transparent"
        border.width: 1.5
        border.color: Theme.accent
    }
}
