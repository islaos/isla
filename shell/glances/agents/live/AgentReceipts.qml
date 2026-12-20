// The receipts of the agents live activity: resolved prompts show a receipt, then leave every island.
import QtQuick
import Quickshell
import qs.services.island
import qs.services.paseo
import "agents.js" as A

// Once resolved, anywhere, a prompt's receipt shows for 900 ms and the
// prompt leaves every island; the receipt itself goes 3 s after.
Scope {
    id: root

    // Requests just resolved: id to { outcome, by, text } (the receipt).
    property var receipts: ({})
    // Keys leaving after their receipt: [{ key, at }].
    property var leaving: []

    function askKey(requestId) {
        return "ask:" + requestId;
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

    // Prompts gone with no resolution (their agent removed, the daemon
    // lost, the helper restarted): their temps and ears leave every
    // island. Runs 2 s after the agents change, past the helper's own
    // wait for a late resolution, so a receipt always gets its turn.
    function prune() {
        const pending = new Set(Paseo.prompts.map(p => p.id));
        const stale = id => !pending.has(id) && !receipts[id];
        for (const d of Decks.all)
            dropStale(d, stale);
    }

    function dropStale(d, stale) {
        for (const t of d.temps.list) {
            if (t.id === "agentask" && stale(t.data.requestId))
                d.temps.gone(t.key);
        }
        for (const e of d.bubbles.ears) {
            if (e.key.startsWith("ask:") && stale(e.key.slice(4)))
                d.bubbles.dropEar(e.key);
        }
        if (d.openKey.startsWith("ask:") && stale(d.openKey.slice(4)))
            d.close("gone");
    }

    Connections {
        target: Paseo

        function onResolved(agentId, requestId, outcome, by) {
            root.settle(agentId, requestId, outcome, by);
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
}
