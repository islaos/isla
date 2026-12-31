// The Home glance: the resting pill, its expanded and workspace flash forms, its quick actions; a click opens the panel.
import QtQuick
import qs.glances.kit
import qs.services.state
import qs.services.system

GlanceDef {
    name: "home" // i18n: not text
    label: qsTrId("glances.homeGlance.home")
    glyph: Theme.glyph.monitor
    bubbleable: false
    hideable: false
    row: Component {
        HomeRow {}
    }

    // Home opens the panel (ExpandedView), not a card.
    function activate(deck, entry) {
        deck.openScreen("panel");
        return true;
    }

    function menuHead(entry) {
        return {
            glyph: Theme.glyph.monitor,
            //: Before the time, which shows in bold.
            text: qsTrId("glances.homeGlance.home2"),
            bold: Clock.time
        };
    }

    // The mock's homeActions (src/content/actions.js), in its order.
    function actions(entry) {
        return [
            {
                label: qsTrId("glances.homeGlance.editGlances"),
                glyph: String.fromCodePoint(0xF03EB),
                run: deck => deck.edit.enter()
            },
            {
                label: qsTrId("glances.homeGlance.doNotDisturb"),
                glyph: IslaState.dnd ? Theme.glyph.bellOff : Theme.glyph.bellOutline,
                on: IslaState.dnd,
                keep: true,
                run: deck => IslaState.toggleDnd()
            },
            {
                label: qsTrId("glances.homeGlance.pinExpandedPill"),
                glyph: String.fromCodePoint(IslaState.pinned ? 0xF0403 : 0xF0931),
                on: IslaState.pinned,
                keep: true,
                run: deck => {
                    IslaState.togglePinned();
                    deck.home.pinHere();
                }
            },
            {
                label: qsTrId("glances.homeGlance.notifications"),
                glyph: Theme.glyph.bell,
                run: deck => deck.openScreen("notifications")
            },
            {
                label: qsTrId("glances.homeGlance.islandSettings"),
                glyph: Theme.glyph.island,
                run: deck => SettingsApp.open(deck.screenName, "island")
            }
        ];
    }
}
