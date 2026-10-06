// The Início glance: the resting pill, its expanded and workspace flash forms, its quick actions; a click opens the panel.
import QtQuick
import qs.glances.kit
import qs.services.state
import qs.services.system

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

    function menuHead(entry) {
        return {
            glyph: Theme.glyph.monitor,
            text: "Início, ",
            bold: Clock.time
        };
    }

    // The mock's homeActions (src/content/actions.js), in its order.
    function actions(entry) {
        return [
            {
                label: "Editar glances",
                glyph: String.fromCodePoint(0xF03EB),
                run: deck => deck.edit.enter()
            },
            {
                label: "Não perturbe",
                glyph: IslaState.dnd ? Theme.glyph.bellOff : String.fromCodePoint(0xF009C),
                on: IslaState.dnd,
                keep: true,
                run: deck => IslaState.toggleDnd()
            },
            {
                label: "Fixar a pílula expandida",
                glyph: String.fromCodePoint(IslaState.pinned ? 0xF0403 : 0xF0931),
                hint: "Super+I",
                on: IslaState.pinned,
                keep: true,
                run: deck => {
                    IslaState.togglePinned();
                    deck.home.pinHere();
                }
            },
            {
                label: "Notificações",
                glyph: Theme.glyph.bell,
                run: deck => deck.openScreen("notifications")
            },
            {
                label: "Configurações da ilha",
                glyph: Theme.glyph.settings,
                run: deck => deck.openScreen("settings")
            }
        ];
    }
}
