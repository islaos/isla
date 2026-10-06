pragma Singleton

// The meeting live activity's island mechanics: Calendar.meeting read for the views, the room that opens by itself, the pill-local modes.
import QtQuick
import Quickshell
import qs.glances.call.parts
import qs.services.calendar
import qs.services.island
import "../../calendar/widgets/fmt.js" as Fmt

// The calendar owns the phases (Calendar.meeting.phase, calendar-final
// SPEC 6.1); this reads them for the rows and cards and runs the island
// side (SPEC 6.2): every escalating step pages the focused island back to
// the meeting when it is passive; `wait`, `start` and the overlap choice
// (`conflict`) open the card by themselves there, only from a passive
// pill. Over an open view `attention` lights the meeting's pager dot and
// the card opens when that view closes. Esc folds it until the next
// phase. With the meeting or the calendar in a bubble nothing opens: the
// escalation lives in the bubble (its pulse, `alert`).
Singleton {
    id: root

    readonly property var meeting: Calendar.meeting
    readonly property string phase: meeting ? meeting.phase : ""
    readonly property var options: meeting && meeting.options ? meeting.options.slice().sort((a, b) => a.start - b.start) : []
    // The meeting the views show: the earlier option while choosing.
    readonly property var event: meeting ? (phase === "conflict" && options.length > 0 ? options[0] : meeting.event) : null
    readonly property string eventId: event ? event.id : ""
    // The other meeting of an overlap (after "Decide later" too).
    readonly property var clash: options.length > 1 ? (options.find(o => o.id !== eventId) ?? null) : null
    readonly property real now: LiveStyle.now
    // Milliseconds to the start (negative once it began).
    readonly property real lead: event ? event.start.getTime() - now : 0
    // The call counts from max(joinedAt, start).
    readonly property real from: event ? Math.max(meeting.joinedAt || 0, event.start.getTime()) : 0
    readonly property real elapsedMs: Math.max(0, now - from)
    // The call row's and the mini's elapsed time ("in room" before the start).
    readonly property string elapsed: event && now < event.start.getTime() ? "in room" : Fmt.clock(elapsedMs)
    readonly property int endedMin: {
        if (!event)
            return 0;
        if (!meeting.endedAt)
            return Math.max(1, Math.round((event.end - event.start) / 60000));
        return Math.max(1, Math.round((meeting.endedAt - from) / 60000));
    }
    // The ended note leaves after 4 s.
    property bool expired: false
    readonly property bool shown: meeting !== null && !expired
    // The Calendar glance is a bubble on some monitor: the meeting lives in
    // that bubble (its mini, pulse and waiting room), not in the carousel.
    readonly property bool calendarBubbled: Decks.all.some(d => d.bubbles && d.bubbles.names.includes("calendar"))
    // The bubble pulse (T-2 to T+3).
    readonly property bool alert: phase === "wait" || phase === "start"
    // Phases whose card opens by itself.
    readonly property bool opens: alert || phase === "conflict"
    property bool attention: false
    // Esc folded the card until the next phase.
    property bool folded: false
    // The late row's x (or Esc): the compact lateMin row until the next phase.
    property bool lateFolded: false
    // The waiting room's decline mode for that event id, and its note.
    property string declineId: ""
    property string note: ""
    // The deck the card waits on while `attention` holds.
    property var waiting: null
    property bool roomOpen: false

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

    // The waiting room in its decline mode (the quick action "Decline…").
    function startDecline(id) {
        declineId = id;
        note = "";
    }

    function clearDecline() {
        declineId = "";
        note = "";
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

    // A new phase: the focused island escalates (opens the card by itself
    // from a passive pill); every other output pages to the live item, so
    // it shows the compact count (SPEC 6.1, "Other outputs").
    function escalate() {
        if (!shown || calendarBubbled)
            return;
        const focused = Decks.focused();
        for (const d of Decks.all)
            if (d !== focused && passive(d) && d.currentKey !== "meeting")
                jumpHere(d);
        if (focused)
            escalateOn(focused);
    }

    function escalateOn(d) {
        if (!opens && d.openKey === "meeting")
            d.close("meeting");
        if (opens && !folded) {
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

    // The calendar popped out as a bubble takes the escalation: the
    // meeting's card leaves the pills (the bubble opens into the room).
    onCalendarBubbledChanged: {
        if (!calendarBubbled)
            return Qt.callLater(escalate);
        attention = false;
        waiting = null;
        for (const d of Decks.all)
            if (d.openKey === "meeting")
                d.close("meeting");
    }

    onPhaseChanged: {
        folded = false;
        lateFolded = false;
        attention = false;
        waiting = null;
        expired = false;
        clearDecline();
        if (phase === "ended")
            ending.restart();
        else
            ending.stop();
        if (phase !== "")
            Qt.callLater(escalate);
        else
            Qt.callLater(closeGone);
    }

    // The meeting left (ended, declined, data reset): its open card goes too.
    function closeGone() {
        for (const d of Decks.all)
            if (!shown && d.openKey === "meeting")
                d.close("meeting");
    }
    onEventIdChanged: clearDecline()

    Timer {
        id: ending

        interval: 4000
        onTriggered: root.expired = true
    }

    Connections {
        target: root.waiting

        function onClosed(view) {
            const d = root.waiting;
            if (root.attention && root.opens && root.passive(d))
                root.openRoom(d);
        }
    }

    // Esc, a click outside or an answer closing the card folds it until
    // the next phase, and leaves the decline mode.
    Connections {
        target: Decks.focused()
        ignoreUnknownSignals: true

        function onOpenKeyChanged() {
            const open = Decks.focused().openKey === "meeting";
            if (root.roomOpen && !open) {
                if (root.opens)
                    root.folded = true;
                root.clearDecline();
            }
            root.roomOpen = open;
        }
    }
}
