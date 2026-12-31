// The deck's side of Home's hub and the Control center: opening from them, and remembering that what opens then goes back to the view it came from.
import QtQuick

// While run() runs, whatever the deck opens (a card, a notification, the
// notifications screen, the Control center, a temporary glance's own
// view) is marked as opened from a view (`opening`, read by Deck.open and
// openScreen), so it closes back to it: the panel, or `from` ("control"
// for a card the Control center opened). back() reopens that view; one
// that was itself opened from the panel comes back marked so again, so
// its own back still reaches the panel.
QtObject {
    id: panel

    required property var deck

    property bool opening: false
    // The view the last run() came from, and whether the panel had opened it.
    property string returnTo: "panel"
    property bool returnFromPanel: false
    // The back chevron's words for a view opened inside run(), the one
    // source every head reads (cards through GlanceCard.backLabel), and
    // labelFor(view) for a head going back to `view` some other way (the
    // Control center's own pages).
    readonly property string backLabel: labelFor(returnTo)

    function labelFor(view) {
        return view === "control" ? qsTrId("pill.deckPanel.backToControlCenter") : qsTrId("pill.deckPanel.backToPanel");
    }

    function run(work, from) {
        const to = from ?? "panel";
        returnFromPanel = to !== "panel" && deck.fromPanel;
        returnTo = to;
        opening = true;
        try {
            work();
        } finally {
            opening = false;
        }
    }

    // Deck.close for a view opened inside run(): back where it came from.
    function back() {
        const to = returnTo;
        if (returnFromPanel)
            run(() => deck.openScreen(to));
        else
            deck.openScreen(to);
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
