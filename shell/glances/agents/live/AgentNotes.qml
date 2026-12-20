// The finished-turn notes of the agents live activity: queued per agent, then flushed onto the focused island as one peek.
import QtQuick
import Quickshell
import qs.services.island
import qs.services.paseo

// A finished or failed turn is a peek ("agentnote", 3 s, 5 s failed) that
// waits while the island is busy or a prompt is on screen, several
// becoming one; none while Paseo's own window has the keyboard.
Scope {
    id: root

    // Notes waiting for a passive island.
    property var queue: []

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

    // The island can take a note: passive, still, and no prompt on it.
    function free(deck) {
        if (!deck || !deck.temps.passive || deck.moving)
            return false;
        return !deck.current || deck.current.id !== "agentask";
    }

    // What a note says aloud: "<title> failed", "<title> done", or the title.
    function spoken(data) {
        if (data.kind === "failed" || data.kind === "done")
            return data.title + " " + data.kind;
        return data.title;
    }

    // The queued notes onto the focused island once it is free: one as
    // itself, several as "N agents finished".
    function flush() {
        const deck = Decks.focused();
        if (queue.length === 0 || !free(deck))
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
            spoken: spoken(data)
        });
    }

    Timer {
        interval: 400
        repeat: true
        running: root.queue.length > 0
        onTriggered: root.flush()
    }
}
