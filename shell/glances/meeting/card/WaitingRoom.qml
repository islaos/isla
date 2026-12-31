// The calendar's waiting room (mock cl-wait, 420 x about 251): head with the countdown, the RSVP or decline block, the actions.
import QtQuick
import Quickshell
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.glances.parts
import qs.services.state
import "../../calendar/widgets/fmt.js" as Fmt
import "../../calendar/widgets/people/people.js" as People
import "../live/markup.js" as Markup

// calendar-final SPEC 6.1 and live.css: padding 14, gap 12; the head
// "Google Meet · <organizer> organizes · <account label>" (plus " ·
// overlaps <nick>" in danger while another meeting overlaps), the count
// "1:48" over "to start", from T0 "started" above "0:42". The block turns
// into the note chips in the decline mode (LiveMeeting.declineId).
// Reveal stagger: head 60, block 110, actions 160.
Item {
    id: room

    property bool shown: false
    property bool inBubble: false
    property bool fromPanel: false

    signal closeRequested

    readonly property var event: LiveMeeting.event
    readonly property real lead: LiveMeeting.lead
    readonly property bool declining: event !== null && LiveMeeting.declineId === event.id
    readonly property string organizer: {
        const o = event ? event.organizer : null;
        if (!o || !(o.name || o.email || o.self))
            return qsTrId("glances.waitingRoom.noOrganizer");
        return o.self ? qsTrId("glances.waitingRoom.youOrganize") : qsTrId("glances.waitingRoom.organizes").arg(People.first(o.name || o.email));
    }
    readonly property string sub: {
        const base = Markup.esc("Google Meet · " + organizer + " · " + (event ? event.accountLabel || "" : "")); // i18n: not text
        const clash = LiveMeeting.clash;
        return clash ? base + Markup.tint(" · " + qsTrId("glances.waitingRoom.overlaps").arg(Fmt.nick(clash.title)), Theme.danger, false) : base;
    }

    implicitHeight: column.implicitHeight + 28

    function answer(run) {
        closeRequested();
        run();
    }

    // Scene hooks (isladevcalendar call room <fn>): Decline, as its button,
    // and a note chip by its text ("" clears it), as a click on it.
    function decline() {
        if (event)
            LiveMeeting.startDecline(event.id);
    }
    function pickNote(text) {
        LiveMeeting.note = LiveMeeting.note === text ? "" : text;
    }

    // Lets the scene driver reach this room (ISLA_DEV=1 only).
    Loader {
        active: Quickshell.env("ISLA_DEV") === "1" // i18n: not text
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "room";
            item.view = room;
        }
    }

    Column {
        id: column

        x: 14
        y: 14
        width: parent.width - 28
        spacing: 12

        Section {
            shown: room.shown
            delay: 60

            RoomHead {
                id: head

                width: parent.width
                glyph: CalGlyph.video
                tone: room.event ? room.event.color : Theme.accent
                title: room.event ? room.event.title : ""
                sub: room.sub
                count: Fmt.clock(Math.abs(room.lead))
                countLabel: room.lead > 0 ? qsTrId("glances.waitingRoom.toStart") : qsTrId("glances.waitingRoom.started")
                labelAbove: room.lead <= 0
                chevron: room.inBubble
                back: room.fromPanel
                onFold: room.closeRequested()
            }
        }

        Section {
            shown: room.shown
            delay: 110

            Item {
                width: parent.width
                height: room.declining ? decline.implicitHeight : rsvp.implicitHeight

                RoomBlock {
                    id: rsvp

                    width: parent.width
                    visible: !room.declining
                    event: room.event
                }
                DeclineBlock {
                    id: decline

                    width: parent.width
                    visible: room.declining
                    event: room.event
                }
            }
        }

        Section {
            shown: room.shown
            delay: 160

            RoomActions {
                width: parent.width
                event: room.event
                declining: room.declining
                pulse: room.lead <= 0
                onAnswer: run => room.answer(run)
            }
        }
    }
}
