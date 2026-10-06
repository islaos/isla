pragma ComponentBehavior: Bound

// An open row's details inline in the Agenda card: time and length, place and room, overlaps, who accepted, the RSVP, and Join, Copy link, Details.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.services.calendar
import qs.services.state
import qs.ui
import "../../widgets/fmt.js" as Fmt

// Fill, radius 0 0 14 14 (continues the open row), padding 2 10 10 60,
// gap 8, margin-bottom 4, 12.5 px ink dim. Up to 2 overlap lines in danger
// ("Overlaps 2:30 PM <short title> <account>"); the people line counts the
// other attendees; the actions are 28 px.
Item {
    id: peek

    // The model's peek item: event, soon, invite, asked, response, conflicts.
    property var item
    // The bars' x: the content starts there (60 with the 40 px time column).
    property real inset: 60

    signal answered(string response)

    readonly property var event: item.event
    readonly property int confirmed: Fmt.count(event, "accepted")
    readonly property int waiting: Fmt.count(event, "needsAction")

    implicitHeight: body.implicitHeight + 2 + 4

    Rectangle {
        width: parent.width
        height: parent.height - 4
        radius: 14
        topLeftRadius: 0
        topRightRadius: 0
        color: Theme.fill
    }

    Column {
        id: body

        x: peek.inset
        y: 2
        width: parent.width - peek.inset - 10
        spacing: 8
        bottomPadding: 10

        PeekLine {
            glyph: CalGlyph.clockOutline

            Line {
                tnum: true
                text: Fmt.span(peek.event) + " · " + Fmt.dur(Fmt.lengthOf(peek.event))
            }
        }
        PeekLine {
            visible: !!peek.event.location
            glyph: CalGlyph.mapMarker

            Line {
                text: peek.event.location || ""
            }
        }
        PeekLine {
            visible: !!peek.event.room
            glyph: CalGlyph.door

            Line {
                text: peek.event.room || ""
            }
        }
        Repeater {
            model: peek.item.conflicts

            // "Overlaps 2:30 PM <title> <account> <mark>": only the title elides.
            delegate: Item {
                id: clash

                required property var modelData

                width: body.width
                implicitHeight: Math.max(18, at.implicitHeight)

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Glyph {
                        width: 14
                        size: 14
                        color: Theme.danger
                        text: CalGlyph.calAlert
                    }
                    CalText {
                        id: at

                        size: 12.5
                        color: Theme.inkDim
                        text: "Overlaps " + Fmt.hm(clash.modelData.start)
                    }
                    CalText {
                        width: Math.max(0, Math.min(implicitWidth, clash.width - 14 - at.implicitWidth - who.implicitWidth - 14 - 32))
                        size: 12.5
                        bold: true
                        elide: Text.ElideRight
                        text: Fmt.short(clash.modelData.title)
                    }
                    CalText {
                        id: who

                        size: 12.5
                        color: Theme.inkDim
                        text: clash.modelData.accountLabel || ""
                    }
                    AccountMark {
                        width: 14
                        event: clash.modelData
                        force: true
                    }
                }
            }
        }
        Item {
            visible: Fmt.others(peek.event).length > 0
            width: body.width
            implicitHeight: Math.max(18, faces.implicitHeight, count.implicitHeight)

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Faces {
                    id: faces

                    anchors.verticalCenter: parent.verticalCenter
                    event: peek.event
                    max: 4
                    size: 22
                }
                CalText {
                    id: count

                    anchors.verticalCenter: parent.verticalCenter
                    size: 12.5
                    color: Theme.inkDim
                    textFormat: Text.StyledText
                    text: peek.confirmed + " accepted" + (peek.waiting > 0 ? "<font color=\"" + Theme.inkFaint + "\"> · " + peek.waiting + " no reply</font>" : "")
                }
            }
        }
        RsvpBlock {
            visible: peek.item.invite || peek.item.asked
            item: peek.item
            onAnswered: response => peek.answered(response)
        }
        Item {
            width: body.width
            implicitHeight: actions.implicitHeight + 2

            RowLayout {
                id: actions

                y: 2
                width: parent.width
                spacing: 6

                CalButton {
                    visible: Fmt.isMeet(peek.event)
                    size: "sm"
                    look: peek.item.soon ? "accent" : ""
                    glyph: CalGlyph.video
                    text: "Join"
                    onClicked: Calendar.join(peek.event.id)
                }
                CalButton {
                    visible: Fmt.isMeet(peek.event)
                    size: "sm"
                    glyph: CalGlyph.copy
                    text: "Copy link"
                    onClicked: Calendar.copyLink(peek.event.id)
                }
                Item {
                    Layout.fillWidth: true
                }
                // Padding 0 8 0 10 in the mock: 9 on each side here.
                CalButton {
                    size: "sm"
                    look: "ghost"
                    pad: 9
                    text: "Details"
                    tail: CalGlyph.chevronRight
                    onClicked: Calendar.openEvent(peek.event.id)
                }
            }
        }
    }

    // A text that fills the rest of its line and elides.
    component Line: CalText {
        Layout.fillWidth: true
        size: 12.5
        color: Theme.inkDim
        elide: Text.ElideRight
    }

    // A text that never shrinks.
    component Fixed: CalText {
        Layout.minimumWidth: implicitWidth
        size: 12.5
        color: Theme.inkDim
    }
}
