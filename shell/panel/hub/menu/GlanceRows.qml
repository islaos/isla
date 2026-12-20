// The rows of a glance tile's right-click menu (see HubMenu.showGlance).
import QtQuick
import qs.apps.discord
import qs.apps.slack
import qs.apps.telegram
import qs.apps.whatsapp
import qs.apps.ytmusic
import qs.glances
import qs.services.state
import qs.ui

QtObject {
    // Name, Open, Hide from the hub (dimmed when `canHide` is false, so the
    // way back never goes with the last tile), then a Show row per hidden glance.
    function list(def, open, canHide) {
        const rows = [
            {
                header: def.label
            },
            {
                text: "Open",
                glyph: Theme.glyph.openInNew,
                action: open
            },
            {
                text: "Hide from the hub",
                glyph: Theme.glyph.eyeOff,
                enabled: canHide,
                action: () => IslaState.setHubGlance(def.name, false)
            }
        ];
        rows.push(...hiddenRows());
        return rows;
    }

    // The way back for "Hide from the hub": one "Show <glance> in the hub"
    // row per glance left out that could have a tile (flat rows, since the
    // hub is too narrow for a submenu beside the menu). Empty when none.
    function hiddenRows() {
        const defs = IslaState.hubGlancesHidden.map(n => Glances.def(n)).filter(d => d !== null && d.available);
        return defs.map(d => ({
                    text: "Show " + d.label + " in the hub",
                    glyph: Theme.glyph.eye,
                    action: () => IslaState.setHubGlance(d.name, true)
                }));
    }
}
