// An agent's prompt as a temporary glance ("agentask"): its row in the pill, the card that answers it, and its quick actions.
import QtQuick
import qs.glances.agents.ask
import qs.glances.agents.live
import qs.glances.kit
import qs.services.paseo

// Never a carousel glance of its own: Agents hands the focused island
// { key: "ask:<request id>", id: "agentask", kind: "temp", data:
// { requestId } } (or an ear) for a fresh prompt, and takes it away once
// the prompt resolves. It never leaves by time, never bubbles and keeps
// the island from resting. A click opens the card. Quick actions: Open
// in Paseo, then the prompt's own actions (a permission).
GlanceDef {
    name: "agentask"
    label: "Agent"
    glyph: String.fromCodePoint(0xF06A9)
    bubbleable: false
    hideable: false
    available: false
    busyGuard: true
    row: Component {
        AskRow {}
    }
    card: Component {
        AskCard {}
    }

    function promptOf(entry) {
        return entry && entry.data ? Paseo.prompt(entry.data.requestId) : null;
    }

    function menuHead(entry) {
        const p = promptOf(entry);
        const a = p ? Paseo.agent(p.agentId) : null;
        return {
            glyph: glyph,
            text: "",
            bold: a ? a.title : "Agent",
            tail: a ? ", " + a.workspace : ""
        };
    }

    // Open in Paseo comes first: the menu opened from the keyboard
    // focuses its first row, and Enter there must never allow.
    function actions(entry) {
        const p = promptOf(entry);
        if (!p)
            return [];
        return [
            {
                label: "Open in Paseo",
                glyph: String.fromCodePoint(0xF03CC),
                run: (deck, e) => Paseo.open(p.agentId)
            }
        ].concat(p.actions.map(action => ({
                    label: action.label,
                    glyph: action.behavior === "allow" ? String.fromCodePoint(0xF012C) : String.fromCodePoint(0xF0156),
                    run: (deck, e) => Paseo.respond(p, {
                            actionId: action.id
                        })
                })));
    }

    // Opens the prompt's card over the origin it arrived on.
    function activate(deck, entry) {
        deck.temps.open(entry.key, "glance", entry);
        return true;
    }
}
