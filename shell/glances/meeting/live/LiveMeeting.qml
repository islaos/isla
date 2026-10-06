pragma Singleton

// The meeting live activity's island mechanics: Calendar.meeting read for the views, and the waiting room that opens by itself.
import QtQuick
import Quickshell
import qs.glances.call.parts
import qs.services.calendar
import qs.services.island
import qs.services.state

// The calendar owns the phases (Calendar.meeting.phase, calendar-final
// SPEC 6.1); this reads them for the rows and cards and runs the island
// side (gestures SPEC 2.4): every escalating step pages the focused
// island back to the meeting when it is passive; `wait` and `start` open
// the waiting room by themselves there, only from a passive pill. Over an
// open view `attention` lights the meeting's pager dot and the room
// opens when that view closes. Esc folds the room until the next phase.
// With the meeting in a bubble nothing opens: the bubble pulses (`alert`).
Singleton {
    id: root

    readonly property var meeting: Calendar.meeting
    readonly property string phase: meeting ? meeting.phase : ""
    readonly property var event: meeting ? (phase === "conflict" && meeting.options && meeting.options.length > 0 ? meeting.options[0] : meeting.event) : null
    readonly property var options: meeting && meeting.options ? meeting.options : []
    // Seconds to the start (negative once it began).
    readonly property real lead: event ? (event.start.getTime() - LiveStyle.now) / 1000 : 0
    readonly property string elapsed: meeting && meeting.joinedAt ? LiveStyle.clockText((LiveStyle.now - meeting.joinedAt) / 1000) : "0:00"
    readonly property int endedMin: meeting && meeting.endedAt && meeting.joinedAt ? Math.max(1, Math.round((meeting.endedAt - meeting.joinedAt) / 60000)) : 0
    readonly property var attendees: event && event.attendees ? event.attendees : []
    readonly property var going: attendees.filter(a => a.response === "accepted")
    readonly property int maybe: attendees.filter(a => a.response === "tentative").length
    readonly property int declined: attendees.filter(a => a.response === "declined").length
    readonly property string app: event && (event.meetUrl || event.meetCode) ? "Google Meet" : (event ? event.location || "" : "")
    readonly property string start: event ? LiveStyle.hm(event.start) : ""
    readonly property string end: event ? LiveStyle.hm(event.end) : ""
    // The Meet address without the scheme ("meet.google.com/xkp-qwrt-tyu"), and the link.
    readonly property string link: event ? (event.meetUrl ? event.meetUrl.replace(/^https?:\/\//, "") : event.meetCode ? "meet.google.com/" + event.meetCode : "") : ""
    readonly property string url: link !== "" ? "https://" + link : ""
    // The calendar's colour, for the dot and the tile.
    readonly property color tone: event && event.color ? event.color : Theme.accent
    // The ended note leaves after 4 s.
    property bool expired: false
    readonly property bool shown: meeting !== null && !expired
    readonly property bool alert: phase === "wait" || phase === "start"
    property bool attention: false
    // Esc folded the room until the next phase.
    property bool folded: false
    // The deck the room waits on while `attention` holds.
    property var waiting: null
    property bool roomOpen: false

    function copyLink() {
        if (url !== "")
            Quickshell.clipboardText = url;
    }

    function passive(deck): bool {
        return deck !== null && !deck.busy && !deck.gesture;
    }

    function entry() {
        return {
            key: "meeting",
            id: "meeting",
            kind: "live",
            data: null
        };
    }

    // A jump of this island alone, never mirrored under the sync setting.
    function jumpHere(d) {
        if ("localMove" in d)
            d.localMove = true;
        d.jumpTo("meeting");
    }

    function openRoom(d) {
        attention = false;
        waiting = null;
        if (d.currentKey !== "meeting")
            jumpHere(d);
        d.open(entry());
    }

    // A new phase on the focused island.
    function escalate() {
        const d = Decks.focused();
        if (!d || !shown || d.bubbles.names.includes("meeting"))
            return;
        if (!alert && d.openKey === "meeting" && phase !== "conflict")
            d.close("meeting");
        if (alert && !folded) {
            if (d.openKey === "meeting")
                return;
            if (passive(d))
                return openRoom(d);
            attention = true;
            waiting = d;
            return;
        }
        if (passive(d) && d.currentKey !== "meeting")
            jumpHere(d);
    }

    onPhaseChanged: {
        folded = false;
        attention = false;
        waiting = null;
        expired = false;
        if (phase === "ended")
            ending.restart();
        else
            ending.stop();
        if (phase !== "")
            Qt.callLater(escalate);
    }

    Timer {
        id: ending

        interval: 4000
        onTriggered: root.expired = true
    }

    Connections {
        target: root.waiting

        function onClosed(view) {
            const d = root.waiting;
            if (root.attention && root.alert && root.passive(d))
                root.openRoom(d);
        }
    }

    // Esc, a click outside or an answer closing the room folds it until
    // the next phase.
    Connections {
        target: Decks.focused()
        ignoreUnknownSignals: true

        function onOpenKeyChanged() {
            const open = Decks.focused().openKey === "meeting";
            if (root.roomOpen && !open && root.alert)
                root.folded = true;
            root.roomOpen = open;
        }
    }
}
