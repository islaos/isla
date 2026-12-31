// The choice between two overlapping meetings (mock cl-choice, 420 x about 339): head, timeline, the two options, the footer.
import QtQuick
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.glances.parts
import qs.services.calendar
import qs.services.state
import "../../calendar/widgets/fmt.js" as Fmt
import "../../../services/i18n/fill.js" as Fill
import "../live/markup.js" as Markup

// calendar-final SPEC 6.1 overlap: padding 14, gap 12; the danger tile,
// "Two events at <later start>" over "<a> starts in 9:55 · <b> at
// 2:30 PM"; the timeline (margin 0 8); the options side by side (gap
// 8, equal heights). Picking one drops the other with an optional note;
// every final choice goes through Calendar.choose and closes the card.
// Reveal stagger 60, 100, 140, 180.
Item {
    id: choice

    property bool shown: false
    property bool inBubble: false
    property bool fromPanel: false
    property string kept: ""
    property string note: ""

    signal closeRequested

    readonly property var a: LiveMeeting.options.length > 1 && LiveMeeting.options[0] && LiveMeeting.options[1] ? LiveMeeting.options[0] : null
    readonly property var b: a ? LiveMeeting.options[1] : null
    readonly property var dropped: kept === "" || !a ? null : (kept === a.id ? b : a)
    readonly property string later: a ? Fmt.hm(new Date(Math.max(a.start, b.start))) : ""

    implicitHeight: column.implicitHeight + 28

    function finish(id, note) {
        closeRequested();
        Calendar.choose(id, note);
    }

    function pick(id) {
        [kept, note] = [id, ""];
    }

    onShownChanged: pick("")
    onAChanged: pick("")

    Column {
        id: column

        x: 14
        y: 14
        width: parent.width - 28
        spacing: 12

        Section {
            shown: choice.shown
            delay: 60

            RoomHead {
                width: parent.width
                glyph: CalGlyph.calAlert
                tone: Theme.danger
                title: Fill.fill(qsTrId("glances.meetingChoice.twoEventsAt"), [choice.later])
                sub: choice.a ? Markup.esc(Fill.fill(qsTrId("glances.meetingChoice.startsInAt"), [Fmt.nick(choice.a.title), Fmt.clock(choice.a.start - LiveMeeting.now), Fmt.nick(choice.b.title), Fmt.hm(choice.b.start)])) : ""
                chevron: choice.inBubble
                back: choice.fromPanel
                onFold: choice.closeRequested()
            }
        }

        Section {
            shown: choice.shown
            delay: 100

            ChoiceTimeline {
                x: 8
                width: parent.width - 16
                a: choice.a
                b: choice.b
                now: LiveMeeting.now
            }
        }

        Section {
            shown: choice.shown
            delay: 140

            Row {
                width: parent.width
                spacing: 8

                OptionCard {
                    id: optA

                    width: (parent.width - 8) / 2
                    height: Math.max(optA.implicitHeight, optB.implicitHeight)
                    event: choice.a
                    mode: choice.kept === "" ? "" : choice.a && choice.kept === choice.a.id ? "kept" : "drop"
                    note: choice.note
                    onPicked: choice.pick(choice.a.id)
                    onNotePicked: text => choice.note = text
                }
                OptionCard {
                    id: optB

                    width: (parent.width - 8) / 2
                    height: Math.max(optA.implicitHeight, optB.implicitHeight)
                    event: choice.b
                    mode: choice.kept === "" ? "" : choice.b && choice.kept === choice.b.id ? "kept" : "drop"
                    note: choice.note
                    onPicked: choice.pick(choice.b.id)
                    onNotePicked: text => choice.note = text
                }
            }
        }

        Section {
            shown: choice.shown
            delay: 180

            ChoiceFoot {
                width: parent.width
                kept: choice.kept !== ""
                dropInvite: choice.dropped !== null && choice.dropped.invite === true
                later: choice.later
                onBoth: choice.finish("both")
                onDecideLater: choice.finish("later")
                onConfirm: choice.finish(choice.kept, choice.note)
                onBack: choice.pick("")
            }
        }
    }
}
