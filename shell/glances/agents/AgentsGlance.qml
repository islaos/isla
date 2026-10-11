// The agents glance: Paseo's agents after Home, live at the front while one waits; its row, mini, overview card and quick actions.
import QtQuick
import qs.glances.agents.live
import qs.glances.agents.overview
import qs.glances.kit
import qs.services.paseo

// Available while the daemon reports agents that run, wait or finished
// unseen. A carousel glance (IslaState.glanceNames, after Home) that
// turns live (rank 15, under a call and a meeting) and the rest target
// while an agent waits for an answer, with the accent pager dot. A click
// opens the overview. Quick actions: Review (the first waiting prompt),
// Open Paseo.
GlanceDef {
    name: "agents"
    label: "Agents"
    glyph: String.fromCodePoint(0xF06A9)
    available: Agents.active
    liveRank: Agents.live ? 15 : 0
    attention: Agents.live
    row: Component {
        AgentsRow {}
    }
    mini: Component {
        AgentsMini {}
    }
    card: Component {
        AgentsCard {}
    }

    function menuHead(entry) {
        return {
            glyph: glyph,
            text: "Agents, ",
            bold: Agents.summary
        };
    }

    function actions(entry) {
        const rows = [];
        const first = Paseo.prompts.length > 0 ? Paseo.prompts[0] : null;
        if (first)
            rows.push({
                label: "Review",
                glyph: String.fromCodePoint(0xF0208),
                run: (deck, e) => Agents.openPrompt(deck, first)
            });
        rows.push({
            label: "Open Paseo",
            glyph: String.fromCodePoint(0xF03CC),
            run: (deck, e) => Paseo.openApp()
        });
        return rows;
    }
}
