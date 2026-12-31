// The Agenda card's header: day tile, long date and what is left of the day, New event and Open calendar, and the chevron back into the bubble or the panel.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.services.calendar
import qs.services.state
import "../widgets/fmt.js" as Fmt
import "../../kit/back-label.js" as BackLabel

// 50 tall, padding 0 4, gap 12: tile 46 x 50 radius 14 (weekday 10.5 bold
// danger caps, day 22 bold on a 24 px line), date 17 bold, line 13 ink dim,
// round 40 px buttons.
Item {
    id: head

    property string line
    property bool inBubble: false
    // Opened from the panel: the chevron goes back there.
    property bool back: false

    signal closeRequested

    readonly property date day: new Date(AgendaClock.now)

    // 50 at 100% text; grows with larger text.
    implicitHeight: Math.max(50, content.implicitHeight)

    RowLayout {
        id: content

        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        spacing: 12

        Rectangle {
            Layout.preferredWidth: Math.max(46, tileText.implicitWidth + 8)
            Layout.preferredHeight: Math.max(50, tileText.implicitHeight + 4)
            radius: 14
            color: Theme.fill

            Column {
                id: tileText

                anchors.centerIn: parent

                CalText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 10.5
                    bold: true
                    font.letterSpacing: 0.5
                    color: Theme.danger
                    text: Fmt.dayShort(head.day)
                }
                CalText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 22
                    bold: true
                    tnum: true
                    text: String(head.day.getDate())
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            CalText {
                Layout.fillWidth: true
                size: 17
                bold: true
                elide: Text.ElideRight
                text: Fmt.dateLong(head.day)
            }
            CalText {
                Layout.fillWidth: true
                size: 13
                color: Theme.inkDim
                elide: Text.ElideRight
                text: head.line
            }
        }
        IconButton {
            size: "lg"
            glyph: CalGlyph.plus
            label: qsTrId("glances.agendaHeader.newEvent")
            onClicked: Calendar.newEvent()
        }
        IconButton {
            size: "lg"
            glyph: CalGlyph.calMonth
            label: qsTrId("glances.agendaHeader.openCalendar")
            onClicked: Calendar.openApp()
        }
        // Grown out of a bubble the chevron shrinks it back; opened from
        // the panel it points left and goes back there.
        IconButton {
            visible: head.inBubble || head.back
            size: "lg"
            bare: true
            dim: true
            // nf-md-chevron_left, or chevron_up
            glyph: head.back ? String.fromCodePoint(0xF0141) : CalGlyph.chevronUp
            label: head.back ? BackLabel.of(head) : qsTrId("glances.agendaHeader.collapseIntoTheBubble")
            onClicked: head.closeRequested()
        }
    }
}
