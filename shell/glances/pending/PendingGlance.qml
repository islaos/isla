// The Pendentes glance: what was kept for later, with its count, always last; a click opens the notifications screen.
import QtQuick
import qs.glances.kit
import qs.services.island
import qs.services.state

// In the carousel only while Pending has something (the deck composes it
// last). Never bubbles, never hidden by hand.
GlanceDef {
    name: "pending"
    label: "Pendentes"
    glyph: Theme.glyph.tray
    bubbleable: false
    hideable: false
    available: Pending.count > 0
    row: Component {
        PendingRow {}
    }

    function menuHead(entry) {
        return {
            glyph: glyph,
            text: "",
            bold: String(Pending.count),
            tail: Pending.count === 1 ? " pendente" : " pendentes"
        };
    }

    function actions(entry) {
        return [
            {
                label: "Marcar tudo como lido",
                glyph: String.fromCodePoint(0xF0139),
                run: () => Pending.clear()
            },
            {
                label: "Abrir pendentes",
                glyph: Theme.glyph.openInNew,
                run: deck => deck.openScreen("notifications")
            }
        ];
    }

    function activate(deck, entry) {
        deck.openScreen("notifications");
        return true;
    }
}
