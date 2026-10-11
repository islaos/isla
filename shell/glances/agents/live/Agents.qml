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
    // Requests just resolved: id to { outcome, by, text } (the receipt).
    property var receipts: ({})
    // Notes waiting for a passive island.
    property var queue: []
    // Keys leaving after their receipt: [{ key, at }].
    property var leaving: []
    // Ticks each second while something runs: the elapsed clocks.
    property real now: Date.now()

    function askKey(requestId) {
        return "ask:" + requestId;
    }

    function askEntry(p) {
        const a = Paseo.agent(p.agentId);
        return {
            key: askKey(p.id),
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
        return receipts[requestId] ?? null;
    }

    function settle(agentId, requestId, outcome, by) {
        receipts = Object.assign({}, receipts, {
            [requestId]: {
                outcome: outcome,
                by: by,
                text: A.receipt(outcome, by)
            }
        });
        leaving = leaving.concat([{
                key: askKey(requestId),
                id: "",
                at: Date.now() + 900
            }, {
                key: "",
                id: requestId,
                at: Date.now() + 3000
            }]);
    }

    // After the receipt the prompt leaves every island and its ears; a
    // while later (cards closed) the receipt goes too.
    function sweep() {
        const due = leaving.filter(l => l.at <= Date.now());
        leaving = leaving.filter(l => l.at > Date.now());
        for (const l of due) {
            for (const d of Decks.all) {
                if (l.key !== "") {
                    d.temps.gone(l.key);
                    d.bubbles.dropEar(l.key);
                }
            }
            if (l.id !== "") {
                const next = Object.assign({}, receipts);
                delete next[l.id];
                receipts = next;
            }
        }
    }

    // A subagent's turn ending is its orchestrator's business: no peek.
    function note(agent, kind, extra) {
        if (!agent || agent.parentId || Paseo.focused)
            return;
        queue = queue.filter(n => n.agentId !== agent.id).concat([Object.assign({
                agentId: agent.id,
                title: agent.title,
                project: agent.project,
                workspace: agent.workspace,
                kind: kind
            }, extra)]);
        // The flush timer takes it (400 ms): turns ending together make one note.
    }

    // The queued notes onto the focused island once it is free: one as
    // itself, several as "N agents finished".
    function flush() {
        const deck = Decks.focused();
        if (queue.length === 0 || !deck || !deck.temps.passive || deck.moving || (deck.current && deck.current.id === "agentask"))
            return;
        if (Paseo.focused) {
            queue = [];
            return;
        }
        const one = queue.length === 1 ? queue[0] : null;
        const data = one ?? {
            kind: "many",
            count: queue.length,
            title: queue.length + " agents finished"
        };
        queue = [];
        deck.temps.arrive({
            key: "note:" + (one ? one.agentId : "many"),
            id: "agentnote",
            kind: "temp",
            data: data,
            dwell: data.kind === "failed" ? 5000 : 3000,
            spoken: data.kind === "failed" ? data.title + " failed" : data.kind === "done" ? data.title + " done" : data.title
        });
    }

    // Prompts gone with no resolution (their agent removed, the daemon
    // lost, the helper restarted): their temps and ears leave every
    // island. Runs 2 s after the agents change, past the helper's own
    // wait for a late resolution, so a receipt always gets its turn.
    function prune() {
        const pending = new Set(Paseo.prompts.map(p => p.id));
        const stale = id => !pending.has(id) && !receipts[id];
        for (const d of Decks.all) {
            for (const t of d.temps.list)
                if (t.id === "agentask" && stale(t.data.requestId))
                    d.temps.gone(t.key);
            for (const e of d.bubbles.ears)
                if (e.key.startsWith("ask:") && stale(e.key.slice(4)))
                    d.bubbles.dropEar(e.key);
            if (d.openKey.startsWith("ask:") && stale(d.openKey.slice(4)))
                d.close("gone");
        }
    }

    Connections {
        target: Paseo

        function onPrompted(prompt, fresh) {
            if (fresh)
                root.arriveAsk(prompt);
        }
        function onResolved(agentId, requestId, outcome, by) {
            root.settle(agentId, requestId, outcome, by);
        }
        function onFinished(agent, durationMs) {
            root.note(agent, "done", {
                durationMs: durationMs ?? 0
            });
        }
        function onFailed(agent, error) {
            root.note(agent, "failed", {
                error: error
            });
        }
        function onAgentsChanged() {
            pruner.restart();
        }
    }

    Timer {
        id: pruner

        interval: 2000
        onTriggered: root.prune()
    }

    Timer {
        interval: 150
        repeat: true
        running: root.leaving.length > 0
        onTriggered: root.sweep()
    }

    Timer {
        interval: 400
        repeat: true
        running: root.queue.length > 0
        onTriggered: root.flush()
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.counts.running > 0
        onTriggered: root.now = Date.now()
    }
}
