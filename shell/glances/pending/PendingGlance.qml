// The Pending glance: what was kept for later, with its count, always last; a click opens the notifications screen.
import QtQuick
import "../../services/i18n/emphasis.js" as Emphasis
import qs.glances.kit
import qs.services.island
import qs.services.state

// In the carousel only while Pending has something (the deck composes it
// last). Never bubbles, never hidden by hand.
GlanceDef {
    name: "pending" // i18n: not text
    label: qsTrId("glances.pendingGlance.pending")
    glyph: Theme.glyph.tray
    bubbleable: false
    hideable: false
    available: Pending.count > 0
    row: Component {
        PendingRow {}
    }

    function menuHead(entry) {
        return Object.assign({
            glyph: glyph
        }, Emphasis.split(qsTrId("glances.pendingGlance.nPending", Pending.count)));
    }

    function actions(entry) {
        return [
            {
                label: qsTrId("glances.pendingGlance.markAllAsRead"),
                glyph: String.fromCodePoint(0xF0139),
                run: () => Pending.clear()
            },
            {
                label: qsTrId("glances.pendingGlance.openPending"),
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
