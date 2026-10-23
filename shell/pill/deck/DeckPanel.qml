// The deck's side of Home's hub: opening a glance from the panel, and remembering that what opens then goes back to the panel.
import QtQuick

// While run() runs, whatever the deck opens (a card, a notification, the
// notifications screen, a temporary glance's own view) is marked as
// opened from the panel (`opening`, read by Deck.open and openScreen),
// so it closes back to the panel.
QtObject {
    id: panel

    required property var deck

    property bool opening: false

    function run(work) {
        opening = true;
        try {
            work();
        } finally {
            opening = false;
        }
    }

    // A hub component: `entry` a carousel entry (the live strip) or a
    // static glance's ({ key, id, kind: "glance" }): its own activate if
    // it has one (a temporary glance's), else its card.
    function open(entry) {
        const d = deck;
        const def = d.defOf(entry);
        if (!def)
            return;
        d.menu.hide();
        run(() => {
            if (!def.activate(d, entry) && def.card)
                d.open(entry);
        });
    }
}
