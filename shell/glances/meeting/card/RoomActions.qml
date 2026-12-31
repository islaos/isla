// The waiting room's actions (mock .cl-acts, 44 tall, gap 6): Join, Snooze 1 min (Dismiss once late), Decline; in the decline mode the send button and Back.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.services.calendar

// Join (accent, flex) pulses from T0; Snooze 1 min and the ghost buttons
// pad 16 at 13.5 px. From T+3 (late, lateMin) the reminder is past:
// Dismiss takes its place (Calendar.dismiss, no reply sent). Decline
// mode: "5 min late" sends "Notify and join later" (Calendar.late),
// another note "Decline and send", none "Decline" (Calendar.decline).
// Join, Snooze, Dismiss and the send button close the card first
// (`answer`), reading the note before the close clears it.
RowLayout {
    id: acts

    property var event: null
    property bool declining: false
    property bool pulse: false

    signal answer(var run)

    readonly property bool lateNote: LiveMeeting.note === "5 min late" // i18n: not text
    readonly property bool late: LiveMeeting.phase === "late" || LiveMeeting.phase === "lateMin"

    spacing: 6

    CalButton {
        Layout.fillWidth: true
        visible: !acts.declining
        size: "lg"
        look: "accent"
        glyph: CalGlyph.video
        text: qsTrId("glances.roomActions.join")
        pulse: acts.pulse
        onClicked: {
            const id = acts.event.id;
            acts.answer(() => Calendar.join(id));
        }
    }
    CalButton {
        visible: !acts.declining
        size: "lg"
        pad: 16
        textSize: 13.5
        text: acts.late ? qsTrId("glances.roomActions.dismiss") : qsTrId("glances.roomActions.snooze1Min")
        onClicked: {
            const id = acts.event.id;
            acts.answer(acts.late ? () => Calendar.dismiss(id) : () => Calendar.snooze(id, 1));
        }
    }
    CalButton {
        visible: !acts.declining
        size: "lg"
        pad: 16
        textSize: 13.5
        look: "ghost"
        text: qsTrId("glances.roomActions.decline")
        onClicked: LiveMeeting.startDecline(acts.event.id)
    }

    CalButton {
        Layout.fillWidth: true
        visible: acts.declining
        size: "lg"
        look: "accent"
        glyph: acts.lateNote ? CalGlyph.send : CalGlyph.close
        text: acts.lateNote ? qsTrId("glances.roomActions.notifyAndJoinLater") : LiveMeeting.note !== "" ? qsTrId("glances.roomActions.declineAndSend") : qsTrId("glances.roomActions.decline")
        onClicked: {
            const id = acts.event.id, note = LiveMeeting.note;
            if (acts.lateNote)
                acts.answer(() => Calendar.late(id, 5));
            else
                acts.answer(() => Calendar.decline(id, note));
        }
    }
    CalButton {
        visible: acts.declining
        size: "lg"
        pad: 16
        textSize: 13.5
        look: "ghost"
        text: qsTrId("glances.roomActions.back")
        onClicked: LiveMeeting.clearDecline()
    }
}
