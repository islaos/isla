// The Agenda card on a day with nothing scheduled: Free day, tomorrow's first event (or that it is free too) and New event.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.services.calendar
import qs.services.state
import qs.ui
import "session/agenda-events.js" as Events
import "../widgets/fmt.js" as Fmt

// Fill, radius 22, padding 26 18 18, centred, gap 6: a 46 px green disc
// with cal_check, "Free day" 16 bold, the weekday line in ink dim, a 40 px
// row with tomorrow's first event (margin 10 0 8), an accent 34 px button.
Rectangle {
    id: free

    readonly property var next: Events.firstLive(Calendar.tomorrow)

    implicitHeight: body.implicitHeight + 26 + 18
    radius: 22
    color: Theme.fill

    Column {
        id: body

        x: 18
        y: 26
        width: parent.width - 36
        spacing: 6

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 46
            height: 50

            Rectangle {
                width: 46
                height: 46
                radius: 23
                color: Theme.successTint

                Glyph {
                    anchors.centerIn: parent
                    size: 22
                    color: Theme.success
                    text: CalGlyph.calCheck
                }
            }
        }
        CalText {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 16
            bold: true
            text: qsTrId("glances.emptyDay.freeDay")
        }
        CalText {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 13
            color: Theme.inkDim
            text: qsTrId("glances.emptyDay.nothingScheduledThis").arg(Fmt.weekday(new Date(AgendaClock.now)))
        }
        Item {
            visible: free.next !== null
            width: parent.width
            height: 58

            Rectangle {
                y: 10
                width: parent.width
                height: 40
                radius: 14
                color: Theme.fill

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10

                    CalText {
                        size: 12
                        color: Theme.inkFaint
                        text: qsTrId("glances.emptyDay.tomorrow")
                    }
                    CalText {
                        size: 13
                        bold: true
                        tnum: true
                        text: free.next ? Fmt.hm(free.next.start) : ""
                    }
                    Rectangle {
                        Layout.preferredWidth: 4
                        Layout.preferredHeight: 20
                        radius: 2
                        color: free.next ? free.next.color : Theme.accent
                    }
                    CalText {
                        Layout.fillWidth: true
                        size: 13.5
                        bold: true
                        elide: Text.ElideRight
                        text: free.next ? free.next.title : ""
                    }
                    AccountMark {
                        event: free.next
                    }
                }
            }
        }
        CalText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: free.next === null
            size: 13
            color: Theme.inkFaint
            text: qsTrId("glances.emptyDay.tomorrowIsFreeToo")
        }
        CalButton {
            anchors.horizontalCenter: parent.horizontalCenter
            look: "accent"
            glyph: CalGlyph.calPlus
            text: qsTrId("glances.emptyDay.newEvent")
            keyCap: "N"
            onClicked: Calendar.newEvent()
        }
    }
}
