// The deck's open view: a glance card or a screen opening, closing back, the layers on top and the announcer.
import QtQuick

// The Deck forwards its public open, close and layer functions here.
Item {
    id: opener

    required property var deck

    // Click or Enter on the current glance; `how` is "click" or "key".
    function activate(how) {
        if (deck.openView !== "")
            return;
        deck.resolve();
        const e = deck.current;
        if (!e)
            return;
        deck.menu.hide();
        const d = deck.defOf(e);
        if (d && d.activate(deck, e, how))
            return;
        if (d && d.card)
            open(e);
    }

    // Opens `entry`'s card on the island; opened inside hub.run (from the
    // panel), closing it goes back to the panel.
    function open(entry) {
        prepareOpen();
        deck.fromPanel = deck.hub.opening;
        deck.openEntry = entry;
        deck.openView = "glance";
        say(qsTrId("pill.deckOpen.open").arg(deck.labelOf(entry)));
        deck.opened("glance");
    }

    // Opens a view that is not a glance card: "panel", "notifications",
    // "control" or "notification".
    function openScreen(view, entry) {
        prepareOpen();
        deck.openEntry = entry ?? deck.current;
        deck.fromPanel = view !== "panel" && deck.hub.opening;
        deck.openView = view;
        say(view === "panel" ? qsTrId("pill.deckOpen.panelOpen") : qsTrId("pill.deckOpen.open").arg(deck.labelOf(deck.openEntry)));
        deck.opened(view);
    }

    function prepareOpen() {
        deck.menu.hide();
        if (deck.edit.on)
            deck.edit.exit(true);
        if (deck.bubbles.cardKey !== "")
            deck.bubbles.closeCard();
    }

    // Back to the same glance with the shrinking pairs. A view opened from
    // the panel or the Control center goes back there on its own close,
    // Esc, a push or the key; a click outside, an app opening or the view's
    // source going away close the island as before.
    function close(how) {
        if (deck.openView === "")
            return;
        if (deck.fromPanel && ["card", "esc", "push", "key"].includes(how)) {
            deck.hub.back();
            return;
        }
        const was = deck.openView;
        deck.openView = "";
        deck.openEntry = null;
        deck.fromPanel = false;
        say(qsTrId("pill.deckOpen.closed").arg(deck.labelOf(deck.current)));
        deck.closed(was);
    }

    // A click outside the island closes the deck's layer on top (the menu
    // card, a bubble card, edit mode, applying it); false when none is up.
    function dismissLayer() {
        if (deck.menu.open)
            deck.menu.hide();
        else if (deck.bubbles.cardKey !== "")
            deck.bubbles.closeCard();
        else if (deck.edit.on)
            deck.edit.exit(true);
        else
            return false;
        return true;
    }

    // Esc: the deck's top layer, else the open view.
    function pressEscape() {
        if (!dismissLayer())
            close("esc");
    }

    function say(text) {
        deck.announcement = text;
        deck.spoke(text);
    }

    function closeForApp() {
        if (deck.appOpen)
            close("app");
    }
}
