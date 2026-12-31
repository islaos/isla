pragma ComponentBehavior: Bound

// One meeting in the choice (mock .cl-opt): its time, title, calendar and people or "invite", "Stay in this one"; kept or dropped with its note.
import QtQuick
import qs.glances.calendar.widgets
import qs.glances.meeting.card.parts
import qs.services.state
import qs.ui
import "../../calendar/widgets/fmt.js" as Fmt
import "../live/markup.js" as Markup

// The fill, radius 20, padding 12 12 12 14, gap 5. The time line 12 dim
// tabular (gap 6: a 7 px dot, "2:00 PM to 3:00 PM", the account mark at the
// end); the title 14 bold, two lines at most, min 36; the meta 12 dim
// (margin-bottom 6); the button at the bottom, as wide as the card.
// `mode` "kept": a 1.5 px accent ring and "Staying here"; "drop": the
// time, title (struck) and meta at 0.55, "Can't go" (an invite "Reply No")
// in danger and the two note chips.
Rectangle {
    id: opt

    property var event: null
    property string mode: ""
    property string note: ""

    signal picked
    signal notePicked(string text)

    readonly property bool invite: event !== null && event.invite === true
    readonly property real fade: mode === "drop" ? 0.55 : 1

    implicitHeight: 12 + column.implicitHeight + (pick.visible ? 5 + pick.height : 0) + 12
    radius: 20
    color: Theme.fill
    border.width: mode === "kept" ? 1.5 : 0
    border.color: Theme.accent

    Column {
        id: column

        x: 14
        y: 12
        width: parent.width - 26
        spacing: 5

        Item {
            width: parent.width
            height: time.implicitHeight
            opacity: opt.fade

            Row {
                spacing: 6

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 7
                    height: 7
                    radius: 3.5
                    color: opt.event ? opt.event.color : Theme.accent
                }
                CalText {
                    id: time

                    size: 12
                    tnum: true
                    color: Theme.inkDim
                    text: opt.event ? Fmt.span(opt.event) : ""
                }
            }
            AccountMark {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                event: opt.event
            }
        }
        CalText {
            width: parent.width
            height: Math.max(36, implicitHeight)
            opacity: opt.fade
            size: 14
            bold: true
            // CSS line-height 1.3 (18.2 px at 14), scaled with the text size.
            lineHeightMode: Text.FixedHeight
            lineHeight: Math.round(18.2 * Theme.text)
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.strikeout: opt.mode === "drop"
            text: opt.event ? opt.event.title : ""
        }
        CalText {
            width: parent.width
            bottomPadding: 6
            opacity: opt.fade
            size: 12
            color: Theme.inkDim
            elide: Text.ElideRight
            textFormat: Text.StyledText
            text: opt.event ? Markup.esc(opt.event.calendar || "") + " · " + (opt.invite ? Markup.tint(qsTrId("glances.optionCard.invite"), Theme.accent, false) : qsTrId("glances.optionCard.nPeople", (opt.event.attendees || []).length)) : ""
        }
        DropNote {
            width: parent.width
            visible: opt.mode === "drop"
            invite: opt.invite
            note: opt.note
            onNotePicked: text => opt.notePicked(text)
        }
    }

    CalButton {
        id: pick

        x: 14
        y: parent.height - 12 - height
        width: parent.width - 26
        visible: opt.mode !== "drop"
        size: "sm"
        look: opt.mode === "kept" ? "accent" : ""
        glyph: opt.mode === "kept" ? CalGlyph.check : ""
        text: opt.mode === "kept" ? qsTrId("glances.optionCard.stayingHere") : qsTrId("glances.optionCard.stayInThisOne")
        onClicked: {
            if (opt.mode === "")
                opt.picked();
        }
    }
}
