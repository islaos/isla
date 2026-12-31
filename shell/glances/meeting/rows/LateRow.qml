// The meeting started without me (mock cl-late, 420 x 56): the danger clock tile, "started 3 min ago", a pulsing Join and the x that dismisses it.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.services.calendar
import qs.services.state
import qs.ui
import "../../calendar/widgets/fmt.js" as Fmt
import "../../../services/i18n/fill.js" as Fill
import "../live/markup.js" as Markup

// .cl-late: padding 0 8, gap 12; the tile 40 radius 13 (clock_alert 20);
// the line's lateness in danger bold (Fmt.rel); Join 34 pulsing; the x
// (28, bare, dim) dismisses the meeting (Calendar.dismiss, no reply
// sent), so the island goes back to rest. A click on the row opens the
// waiting room (the deck's default).
Reveal {
    id: late

    readonly property var event: LiveMeeting.event

    delay: 80
    fromScale: 0.94
    implicitWidth: 420
    implicitHeight: 56

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 12

        Tile {
            size: 40
            glyphSize: 20
            glyph: CalGlyph.clockAlert
            tone: Theme.danger
        }

        Column {
            id: lines

            Layout.fillWidth: true
            Layout.preferredWidth: 0
            spacing: 3

            TitleLine {
                width: lines.width
                event: late.event
            }
            CalText {
                width: lines.width
                size: 12
                tnum: true
                color: Theme.inkDim
                elide: Text.ElideRight
                textFormat: Text.StyledText
                text: Markup.tint(Fill.fill(qsTrId("glances.lateRow.started"), [Fmt.rel(LiveMeeting.lead)]), Theme.danger, true) + " · Google Meet" // i18n: not text
            }
        }

        CalButton {
            size: "md"
            look: "accent"
            glyph: CalGlyph.video
            text: qsTrId("glances.lateRow.join")
            pulse: true
            onClicked: Calendar.join(late.event.id)
        }
        IconButton {
            size: "sm"
            bare: true
            dim: true
            glyph: CalGlyph.close
            label: qsTrId("glances.lateRow.dismiss")
            onClicked: Calendar.dismiss(late.event.id)
        }
    }
}
