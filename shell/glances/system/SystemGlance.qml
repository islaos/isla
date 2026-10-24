// The System glance: CPU load and temperature in the pill, a bubble and the hub tile, the card with every graph (Super+M), Open btop.
import QtQuick
import qs.glances.kit
import qs.services.sampler
import qs.services.state
import "format.js" as Format

// Shown wherever isla-system runs with its sampler (Sampler.available).
// Its views sample only while they are on screen (SamplerWatch).
GlanceDef {
    name: "system"
    label: "System"
    glyph: Theme.glyph.chip
    available: Sampler.available
    row: Component {
        SystemRow {}
    }
    mini: Component {
        SystemMini {}
    }
    hub: Component {
        SystemTile {}
    }
    card: Component {
        SystemCard {}
    }

    function menuHead(entry) {
        return {
            glyph: Theme.glyph.cpu,
            text: "CPU ",
            bold: Format.percent(Sampler.cpu?.usage)
        };
    }

    function actions(entry) {
        return [
            {
                label: "Open btop",
                glyph: Theme.glyph.chip,
                run: () => SystemActions.openBtop()
            }
        ];
    }
}
