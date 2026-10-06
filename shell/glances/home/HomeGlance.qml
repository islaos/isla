// The Início glance: the resting pill, its expanded and workspace flash forms; a click opens the panel.
import QtQuick
import qs.glances.kit
import qs.services.state

GlanceDef {
    name: "home"
    label: "Início"
    glyph: Theme.glyph.monitor
    bubbleable: false
    hideable: false
    row: Component {
        HomeRow {}
    }

    // Início opens the panel (ExpandedView), not a card.
    function activate(deck, entry) {
        deck.openScreen("panel");
        return true;
    }
}
