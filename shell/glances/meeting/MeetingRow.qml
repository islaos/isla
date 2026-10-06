// The meeting live glance's row: one layout per calendar phase, crossfading when the phase changes.
import QtQuick
import qs.glances.call.parts
import qs.glances.kit
import qs.glances.meeting.live
import qs.glances.meeting.rows
import qs.services.state

// gestures SPEC 2.4 and 5: arrive 56 (LiveArrive), count 32 (LiveCount),
// wait and start 56 (the folded waiting room; Entrar pulses at T0), late
// 56, call 32 (LiveCall), ended 40 (the note), conflict 56 (Escolher
// opens LiveChoice). The pill springs to each size.
GlanceRow {
    id: row

    readonly property string phase: LiveMeeting.phase
    readonly property Item form: {
        switch (phase) {
        case "arrive":
            return arrive;
        case "wait":
        case "start":
        case "late":
            return wait;
        case "call":
            return call;
        case "ended":
            return ended;
        case "conflict":
            return conflict;
        }
        return count;
    }

    implicitWidth: form.implicitWidth
    implicitHeight: form.implicitHeight

    ArriveRow {
        id: arrive

        anchors.centerIn: parent
        visible: row.form === this
    }
    CountRow {
        id: count

        anchors.centerIn: parent
        visible: row.form === this
    }
    WaitRow {
        id: wait

        anchors.centerIn: parent
        visible: row.form === this
    }
    InCallRow {
        id: call

        anchors.centerIn: parent
        visible: row.form === this
    }
    EndedNote {
        id: ended

        anchors.centerIn: parent
        visible: row.form === this
        glyph: LiveStyle.checkCircle
        tint: Theme.success
        title: "Reunião encerrada"
        minutes: LiveMeeting.endedMin
    }
    ConflictRow {
        id: conflict

        anchors.centerIn: parent
        visible: row.form === this
        onChoose: row.deck.open(row.entry)
    }
}
