// A web app's right-click menu in the island's look: edit, link, image, selection or page entries for what was clicked.
import QtQuick
import QtWebEngine
import qs.ui

// Replaces QtWebEngine's own context menu (a plain Qt menu with Save page
// and View page source) with the island's ContextMenu. The page asks only
// when the site did not handle the right click itself (Slack's and
// WhatsApp's message menus stay theirs). The entries follow what was
// clicked: a text field's spelling and edit entries, a link, an image, a
// selection, else Back, Forward and Reload. Everything runs on the page
// through its web actions, except links, which leave for the default
// browser (`openExternally`).
Item {
    id: root

    required property WebEngineView view
    // The page's zoom (WebFrame.webZoom): the menu is drawn at it, the
    // size of the page's own menus.
    property real zoom: 1

    // A link to hand to the default browser, as the app's links are.
    signal openExternally(string url)

    // Opens the menu for `request` (WebEngineView.contextMenuRequested)
    // where the pointer was. The request's position is in the view's
    // pixels at any zoom, mapped into the frame's (the view undoes the
    // island's scale); the menu pulls itself inside the page.
    function popup(request) {
        const entries = entriesFor(request);
        const at = view.mapToItem(root, request.position.x, request.position.y);
        if (entries.length > 0)
            menu.popup(at.x, at.y, entries);
    }

    function entriesFor(request) {
        const sections = [entries.spellingEntries(request), entries.linkEntries(request), entries.imageEntries(request)];
        if (request.isContentEditable)
            sections.push(entries.editEntries(request.editFlags));
        else if (request.selectedText !== "")
            sections.push(entries.selectionEntries(request.selectedText));
        if (sections.every(section => section.length === 0))
            sections.push(entries.pageEntries());
        return sections.filter(section => section.length > 0).reduce((all, section) => all.length === 0 ? section : all.concat([
                {
                    separator: true
                }
            ], section), []);
    }

    MenuEntries {
        id: entries

        view: root.view
        onOpenExternally: url => root.openExternally(url)
    }

    ContextMenu {
        id: menu

        panelWidth: 264
        zoom: root.zoom
        // The page takes the keyboard back once the menu is gone.
        onClosed: root.view.forceActiveFocus()
    }
}
