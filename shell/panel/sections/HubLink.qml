// What the hub tells the outside and follows from its deck: the dev hook's report, and the deck closing or letting go of the keys.
import QtQuick
import qs.notifications

QtObject {
    id: link

    // The hub (ExpandedView).
    required property var panel

    // The hub as the dev hook reports it (isladevpanel hub).
    function report() {
        const p = panel;
        return {
            open: p.wanted,
            height: p.implicitHeight,
            sections: p.keys.live.map(s => s.name + ":" + s.count),
            focus: p.keys.focused(),
            live: p.strip.entries.slice(0, p.strip.shown).map(e => e.key),
            glances: p.grid.ordered.map(i => i.id),
            apps: p.grid.apps?.cols ?? 0,
            notifications: p.grid.history?.rows ?? 0,
            history: NotificationCenter.history.length
        };
    }

    readonly property Connections deckWatch: Connections {
        target: link.panel.deck

        function onClosed(view) {
            link.panel.keys.reset();
        }
        // A deck layer (quick actions, a bubble card) let go of the keys.
        function onWantsKeyboardChanged() {
            Qt.callLater(link.panel.refocus);
        }
    }
}
