// The meeting live glance's row: one layout per calendar phase, crossfading (Reveal) when the phase changes.
import QtQuick
import qs.glances.kit
import qs.glances.meeting.live
import qs.glances.meeting.rows

// calendar-final SPEC 6.1: arrive 420 x 56, count 32 (also the folded
// waiting room at wait and start, and the folded choice), late 420 x 56
// (its x gives lateMin), lateMin, call and ended 32 with fit widths. The
// pill springs to the current row's implicit size.
GlanceRow {
    id: row

    readonly property string form: {
        switch (LiveMeeting.phase) {
        case "arrive":
            return "arrive";
        case "late":
            return LiveMeeting.lateFolded ? "lateMin" : "late";
        case "lateMin":
        case "call":
        case "ended":
            return LiveMeeting.phase;
        }
        return "count";
    }
    readonly property Item current: ({
            arrive: arrive,
            count: count,
            late: late,
            lateMin: lateMin,
            call: call,
            ended: ended
        })[form]

    springSize: true
    implicitWidth: current.implicitWidth
    implicitHeight: current.implicitHeight

    ArriveRow {
        id: arrive

        anchors.centerIn: parent
        shown: row.form === "arrive"
    }
    CountRow {
        id: count

        anchors.centerIn: parent
        shown: row.form === "count"
    }
    LateRow {
        id: late

        anchors.centerIn: parent
        shown: row.form === "late"
    }
    LateMinRow {
        id: lateMin

        anchors.centerIn: parent
        shown: row.form === "lateMin"
    }
    CallRow {
        id: call

        anchors.centerIn: parent
        shown: row.form === "call"
    }
    EndedRow {
        id: ended

        anchors.centerIn: parent
        shown: row.form === "ended"
    }
}
