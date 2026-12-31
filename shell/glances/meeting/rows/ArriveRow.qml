// The meeting at T-10 (mock cl-arrive, 420 x 56): ring 38 with the minutes inside, the title and its line, a small Join.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.glances.parts
import qs.services.calendar
import qs.services.state
import qs.ui
import "../../calendar/widgets/fmt.js" as Fmt
import "../../../services/i18n/fill.js" as Fill

// .cl-arr: padding 0 12 0 10, gap 12. The ring (stroke 3, the calendar
// colour, fraction lead / 10 min) holds ceil(lead / 1 min) in 13.5 bold
// over "min" 9 faint; title 14.5 bold and the account mark (gap 7) over
// "starts in 9:59 · Google Meet · 7 people" 12 dim (gap 3).
Reveal {
    id: arrive

    readonly property var event: LiveMeeting.event
    readonly property real lead: LiveMeeting.lead

    delay: 80
    fromScale: 0.94
    implicitWidth: 420
    implicitHeight: 56

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 12
        spacing: 12

        Item {
            implicitWidth: 38
            implicitHeight: 38

            Ring {
                size: 38
                stroke: 3
                color: arrive.event ? arrive.event.color : Theme.accent
                fraction: arrive.lead / 600000
            }
            Column {
                anchors.centerIn: parent
                // Larger text must stay inside the ring's 32 px hole.
                scale: Math.min(1, 31 / Math.max(implicitWidth, implicitHeight))

                CalText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 13.5
                    bold: true
                    tnum: true
                    text: String(Math.max(0, Math.ceil(arrive.lead / 60000)))
                }
                CalText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 9
                    color: Theme.inkFaint
                    text: qsTrId("glances.arriveRow.min")
                }
            }
        }

        Column {
            id: lines

            Layout.fillWidth: true
            Layout.preferredWidth: 0
            spacing: 3

            TitleLine {
                width: lines.width
                event: arrive.event
            }
            CalText {
                width: lines.width
                size: 12
                tnum: true
                color: Theme.inkDim
                elide: Text.ElideRight
                text: Fill.fill(qsTrId("glances.arriveRow.startsInGoogleMeet"), [Fmt.clock(arrive.lead), qsTrId("glances.arriveRow.nPeople", arrive.event && arrive.event.attendees ? arrive.event.attendees.length : 0)])
            }
        }

        CalButton {
            size: "sm"
            look: "accent"
            text: qsTrId("glances.arriveRow.join")
            onClicked: Calendar.join(arrive.event.id)
        }
    }
}
