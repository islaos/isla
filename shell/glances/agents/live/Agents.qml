pragma Singleton

// The agents live activity: Paseo's agents as the glance and the chip read them, and where prompts and finished turns land on the islands.
import QtQuick
import Quickshell
import qs.services.island
import qs.services.paseo
import "agents.js" as A

// A fresh prompt lands on the focused island like a ringing call: a
// temporary glance "agentask" that never leaves by time while the
// island is passive, else an ear beside it; at most three at once (the
// rest wait in the glance). Once resolved, anywhere, its receipt shows
// for 900 ms and it leaves every island. A finished or failed turn is a
// peek ("agentnote", 3 s, 5 s failed) that waits while the island is
// busy or a prompt is on screen, several becoming one; none while
// Paseo's own window has the keyboard.
Singleton {
    id: root

    readonly property var shown: Paseo.online ? A.shown(Paseo.agents) : []
    readonly property var counts: A.counts(shown)
    readonly property bool active: shown.length > 0
    readonly property bool live: counts.waiting > 0
    readonly property bool chip: counts.running > 0 || counts.waiting > 0
    readonly property var sections: Paseo.online ? A.sections(Paseo.agents) : []
    readonly property string summary: A.summary(counts)
    readonly property var queue: notes.queue
    // Ticks each second while something runs: the elapsed clocks.
    property real now: Date.now()

    AgentReceipts {
        id: receipts
    }

    AgentNotes {
        id: notes
    }

    function askEntry(p) {
        const a = Paseo.agent(p.agentId);
        return {
            key: receipts.askKey(p.id),
            id: "agentask",
            kind: "temp",
            data: {
                requestId: p.id
            },
            dwell: 0,
            spoken: A.promptTitle(p, a ? a.providerLabel : "An agent")
        };
    }

    // The prompt's card on `deck` (a waiting row's Review, an ear).
    function openPrompt(deck, p) {
        deck.open(askEntry(p));
    }

    function arriveAsk(p) {
        const deck = Decks.focused();
        if (!deck || deck.temps.list.filter(e => e.id === "agentask").length >= 3)
            return;
        const e = askEntry(p);
        const a = Paseo.agent(p.agentId);
        deck.temps.announce(e, {
            key: e.key,
            glyph: String.fromCodePoint(0xF06A9),
            icon: "",
            title: a ? a.title : "Agent",
            open: () => root.openPrompt(deck, p)
        });
    }

    function receiptOf(requestId) {
        return receipts.receiptOf(requestId);
    }

    Connections {
        target: Paseo

        function onPrompted(prompt, fresh) {
            if (fresh)
                root.arriveAsk(prompt);
        }
        function onFinished(agent, durationMs) {
            notes.note(agent, "done", {
                durationMs: durationMs ?? 0
            });
        }
        function onFailed(agent, error) {
            notes.note(agent, "failed", {
                error: error
            });
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.counts.running > 0
        onTriggered: root.now = Date.now()
    }
}
