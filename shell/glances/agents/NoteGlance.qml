// An agent's finished or failed turn as a short temporary glance ("agentnote"); a click opens the agent in Paseo.
import QtQuick
import qs.glances.agents.note
import qs.glances.kit
import qs.services.paseo

// Agents pushes { key: "note:<agent id>", id: "agentnote", kind: "temp",
// data: { kind: done | failed | many, agentId, title, ... }, dwell } on
// the focused island (3 s, 5 s failed). A click opens the agent in
// Paseo's window; "N agents finished" opens the agents overview.
GlanceDef {
    name: "agentnote"
    label: "Agent"
    glyph: String.fromCodePoint(0xF06A9)
    bubbleable: false
    hideable: false
    available: false
    row: Component {
        NoteRow {}
    }

    function menuHead(entry) {
        return {
            glyph: glyph,
            text: "",
            bold: entry && entry.data ? entry.data.title : "Agent"
        };
    }

    function actions(entry) {
        if (!entry || !entry.data || entry.data.kind === "many")
            return [];
        return [
            {
                label: "Open in Paseo",
                glyph: String.fromCodePoint(0xF03CC),
                run: (deck, e) => Paseo.open(entry.data.agentId)
            }
        ];
    }

    function activate(deck, entry) {
        if (entry.data.kind === "many") {
            deck.temps.open(entry.key, "glance", {
                key: "agents",
                id: "agents",
                kind: "glance",
                data: null
            });
        } else {
            Paseo.open(entry.data.agentId);
            deck.temps.dismiss(entry.key);
        }
        return true;
    }
}
