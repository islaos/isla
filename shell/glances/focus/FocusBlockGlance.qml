// A blocked app's short temporary glance ("focusblock"): its window was closed; a click opens the Focus card, its quick action is Unlock.
import QtQuick
import qs.glances.kit
import qs.services.focus
import qs.services.state

// FocusGuard (services/focus) pushes { key: "focusblock:<n>", id:
// "focusblock", kind: "temp", data: { name, until }, dwell: 5000 } on the
// focused island, or an ear beside a busy one. A click opens the Focus
// card over its origin; Unlock opens it with the wait running.
GlanceDef {
    id: def

    name: "focusblock" // i18n: not text
    label: qsTr("Focus")
    glyph: Theme.glyph.focus
    bubbleable: false
    hideable: false
    available: false
    row: Component {
        FocusBlockRow {}
    }

    function menuHead(entry) {
        const d = entry && entry.data ? entry.data : {};
        return {
            glyph: glyph,
            text: "",
            bold: d.name ? qsTr("%1 is blocked").arg(d.name) : qsTr("This app is blocked")
        };
    }

    function openCard(deck, entry) {
        deck.temps.open(entry.key, "glance", {
            key: "focus",
            id: "focus",
            kind: "glance",
            data: null
        });
    }

    function actions(entry) {
        if (!Focus.active)
            return [];
        return [
            {
                label: qsTr("Unlock"),
                glyph: Theme.glyph.timerSand,
                hint: qsTr("after 60 s"),
                run: deck => {
                    FocusUnlock.start();
                    def.openCard(deck, entry);
                }
            }
        ];
    }

    function activate(deck, entry, how) {
        openCard(deck, entry);
        return true;
    }
}
