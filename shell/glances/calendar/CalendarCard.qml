pragma ComponentBehavior: Bound

// The Agenda card: day tile and today's summary, Hoje with the now line, Amanhã, and the way out to the calendar app.
import QtQuick
import qs.glances.parts
import qs.services.calendar
import qs.services.state
import qs.services.system
import "agenda.js" as Agenda

// Mock x_calendar (420 x 441 with its data, r34): head 50, the list on the
// raised surface (r22, padding 6), the foot row to the app. Past events of today
// collapse to "1 já passou"; up to 5 events ahead today, 3 tomorrow.
CardBody {
    id: card

    // Re-read each minute (Clock.now), to the second.
    readonly property real now: Clock.now.getTime() > 0 ? Date.now() : 0
    readonly property var today: Calendar.today.filter(e => !e.allDay)
    readonly property var ahead: today.filter(e => e.end.getTime() > card.now).slice(0, 5)
    readonly property int past: today.length - today.filter(e => e.end.getTime() > card.now).length
    readonly property var tomorrow: Calendar.tomorrow.filter(e => !e.allDay).slice(0, 3)
    readonly property var next: Calendar.next

    topPadding: 16

    Section {
        shown: card.shown
        delay: 60

        AgendaHead {
            date: Clock.now
            line: Agenda.summary(card.today, card.now)
        }
    }

    Section {
        shown: card.shown
        delay: 100

        Rectangle {
            width: parent.width
            height: list.implicitHeight + 12
            radius: 22
            color: Theme.raised

            Column {
                id: list

                x: 6
                y: 6
                width: parent.width - 12

                SectionLine {
                    title: "Hoje"
                    note: card.today.length + (card.today.length === 1 ? " evento" : " eventos")
                }
                Label {
                    leftPadding: 60
                    topPadding: 2
                    bottomPadding: 3
                    size: 12
                    color: Theme.inkFaint
                    text: card.past + (card.past > 1 ? " já passaram" : " já passou")
                    visible: card.past > 0
                }
                NowLine {}
                Repeater {
                    model: card.ahead

                    AgendaRow {
                        required property var modelData

                        event: modelData
                        now: card.now
                        isNext: card.next !== null && modelData.id === card.next.id
                    }
                }
                SectionLine {
                    title: "Amanhã"
                    note: Agenda.dayName(new Date(card.now + 86400000))
                    visible: card.tomorrow.length > 0
                }
                Repeater {
                    model: card.tomorrow

                    AgendaRow {
                        required property var modelData

                        event: modelData
                        now: card.now
                        isNext: card.next !== null && modelData.id === card.next.id
                    }
                }
            }
        }
    }

    Section {
        shown: card.shown
        delay: 140

        Foot {
            glyph: String.fromCodePoint(0xF0E18)
            text: "Abrir a agenda completa"
            link: true
            onClicked: {
                Calendar.openApp();
                card.closeRequested();
            }
        }
    }

    // Mock .x-cal-sec: the section name in ink dim, a faint note at the right.
    component SectionLine: Item {
        property string title
        property string note

        width: parent ? parent.width : 0
        implicitHeight: 28

        Label {
            x: 10
            y: 6
            size: 12
            bold: true
            color: Theme.inkDim
            text: parent.title
        }
        Label {
            anchors.right: parent.right
            anchors.rightMargin: 10
            y: 6
            size: 12
            color: Theme.inkFaint
            text: parent.note
        }
    }

    // Mock .x-cal-nowline: 2 px danger line with an 8 px dot, 54 px in.
    component NowLine: Item {
        width: parent ? parent.width : 0
        implicitHeight: 12

        Rectangle {
            x: 54
            y: 5
            width: parent.width - 62
            height: 2
            color: Theme.danger
        }
        Rectangle {
            x: 50
            y: 2
            width: 8
            height: 8
            radius: 4
            color: Theme.danger
        }
    }
}
