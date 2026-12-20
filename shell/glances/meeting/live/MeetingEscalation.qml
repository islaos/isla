pragma ComponentBehavior: Bound

// The meeting's escalation on the islands: every new phase pages the focused island back to the meeting and opens the waiting room by itself from a passive pill; Esc folds it until the next phase.
import QtQuick
import Quickshell
import qs.services.island

Scope {
    id: esc

    required property var live

    function passive(deck): bool {
        return deck !== null && !deck.busy && !deck.gesture;
    }

    // A jump of this island alone, never mirrored under the sync setting.
    function jumpHere(d) {
        if ("localMove" in d)
            d.localMove = true;
        d.jumpTo("meeting");
    }

    function openRoom(d) {
        live.attention = false;
        live.waiting = null;
        if (d.currentKey !== "meeting")
            jumpHere(d);
        d.open({
            key: "meeting",
            id: "meeting",
            kind: "live",
            data: null
        });
    }

    // A new phase: the focused island escalates (opens the card by itself
    // from a passive pill); every other output pages to the live item, so
    // it shows the compact count (SPEC 6.1, "Other outputs").
    function escalate() {
        if (!live.shown || live.calendarBubbled)
            return;
        const focused = Decks.focused();
        Decks.all.filter(d => d !== focused && passive(d) && d.currentKey !== "meeting").forEach(jumpHere);
        if (focused)
            escalateOn(focused);
    }

    function escalateOn(d) {
        if (!live.opens && d.openKey === "meeting")
            d.close("meeting");
        if (live.opens && !live.folded) {
            if (d.openKey === "meeting")
                return;
            if (passive(d))
                return openRoom(d);
            live.attention = true;
            live.waiting = d;
            return;
        }
        if (passive(d) && d.currentKey !== "meeting")
            jumpHere(d);
    }

    // The meeting left (ended, declined, data reset): its open card goes too.
    function closeGone() {
        for (const d of Decks.all)
            if (!live.shown && d.openKey === "meeting")
                d.close("meeting");
    }

    // The calendar popped out as a bubble takes the escalation: the
    // meeting's card leaves the pills (the bubble opens into the room).
    Connections {
        target: esc.live

        function onCalendarBubbledChanged() {
            if (!esc.live.calendarBubbled)
                return Qt.callLater(esc.escalate);
            esc.live.attention = false;
            esc.live.waiting = null;
            for (const d of Decks.all)
                if (d.openKey === "meeting")
                    d.close("meeting");
        }

        function onPhaseChanged() {
            esc.live.folded = false;
            esc.live.attention = false;
            esc.live.waiting = null;
            esc.live.expired = false;
            esc.live.clearDecline();
            if (esc.live.phase === "ended")
                ending.restart();
            else
                ending.stop();
            if (esc.live.phase !== "")
                Qt.callLater(esc.escalate);
            else
                Qt.callLater(esc.closeGone);
        }
    }

    Timer {
        id: ending

        interval: 4000
        onTriggered: esc.live.expired = true
    }

    Connections {
        target: esc.live.waiting

        function onClosed(view) {
            const d = esc.live.waiting;
            if (esc.live.attention && esc.live.opens && esc.passive(d))
                esc.openRoom(d);
        }
    }

    // Esc, a click outside or an answer closing the card folds it until
    // the next phase, and leaves the decline mode.
    Connections {
        target: Decks.focused()
        ignoreUnknownSignals: true

        function onOpenKeyChanged() {
            const open = Decks.focused().openKey === "meeting";
            if (esc.live.roomOpen && !open) {
                if (esc.live.opens)
                    esc.live.folded = true;
                esc.live.clearDecline();
            }
            esc.live.roomOpen = open;
        }
    }
}
