// A web app's right-click menu in the island's look: edit, link, image, selection or page entries for what was clicked.
import QtQuick
import QtWebEngine
import qs.services.state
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

    readonly property int maxSuggestions: 5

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
        const sections = [spellingEntries(request), linkEntries(request), imageEntries(request)];
        if (request.isContentEditable)
            sections.push(editEntries(request.editFlags));
        else if (request.selectedText !== "")
            sections.push(selectionEntries(request.selectedText));
        if (sections.every(section => section.length === 0))
            sections.push(pageEntries());
        return sections.filter(section => section.length > 0).reduce((all, section) => all.length === 0 ? section : all.concat([
                {
                    separator: true
                }
            ], section), []);
    }

    function act(action) {
        return () => view.triggerWebAction(action);
    }

    function spellingEntries(request) {
        if (!request.isContentEditable)
            return [];
        return request.spellCheckerSuggestions.slice(0, maxSuggestions).map(word => ({
                    text: word,
                    glyph: Theme.glyph.spelling,
                    action: () => view.replaceMisspelledWord(word)
                }));
    }

    function linkEntries(request) {
        const url = String(request.linkUrl);
        if (url === "")
            return [];
        return [
            {
                text: "Open link in browser",
                glyph: Theme.glyph.openInNew,
                action: () => openExternally(url)
            },
            {
                text: "Copy link address",
                glyph: Theme.glyph.link,
                action: act(WebEngineView.CopyLinkToClipboard)
            }
        ];
    }

    function imageEntries(request) {
        if (request.mediaType !== ContextMenuRequest.MediaTypeImage || String(request.mediaUrl) === "")
            return [];
        return [
            {
                text: "Copy image",
                glyph: Theme.glyph.image,
                action: act(WebEngineView.CopyImageToClipboard)
            },
            {
                text: "Copy image address",
                glyph: Theme.glyph.link,
                action: act(WebEngineView.CopyImageUrlToClipboard)
            },
            {
                text: "Save image to Downloads",
                glyph: Theme.glyph.download,
                action: act(WebEngineView.DownloadImageToDisk)
            }
        ];
    }

    // A text field: each entry is enabled when the page says it can.
    // Shortcuts are spelled as the Desk's menus spell them.
    function editEntries(flags) {
        const rows = [["Undo", Theme.glyph.undo, "Ctrl Z", ContextMenuRequest.CanUndo, WebEngineView.Undo], ["Redo", Theme.glyph.redo, "Ctrl Shift Z", ContextMenuRequest.CanRedo, WebEngineView.Redo], null, ["Cut", Theme.glyph.cut, "Ctrl X", ContextMenuRequest.CanCut, WebEngineView.Cut], ["Copy", Theme.glyph.copy, "Ctrl C", ContextMenuRequest.CanCopy, WebEngineView.Copy], ["Paste", Theme.glyph.paste, "Ctrl V", ContextMenuRequest.CanPaste, WebEngineView.Paste], ["Paste as plain text", Theme.glyph.pastePlain, "Ctrl Shift V", ContextMenuRequest.CanPaste, WebEngineView.PasteAndMatchStyle], ["Select all", Theme.glyph.selectAll, "Ctrl A", ContextMenuRequest.CanSelectAll, WebEngineView.SelectAll]];
        return rows.map(row => row === null ? {
                separator: true
            } : {
                text: row[0],
                glyph: row[1],
                shortcut: row[2],
                enabled: (flags & row[3]) !== 0,
                action: act(row[4])
            });
    }

    function selectionEntries(text) {
        return [
            {
                text: "Copy",
                glyph: Theme.glyph.copy,
                shortcut: "Ctrl C",
                action: act(WebEngineView.Copy)
            },
            {
                text: "Search the web",
                glyph: Theme.glyph.search,
                action: () => openExternally("https://www.google.com/search?q=" + encodeURIComponent(text.trim()))
            }
        ];
    }

    // Back and Forward walk the app's own history, as the mouse's side
    // buttons do (the injected script's back() and forward()).
    function pageEntries() {
        return [
            {
                text: "Back",
                glyph: Theme.glyph.back,
                action: () => view.runJavaScript("window.__isla?.back()")
            },
            {
                text: "Forward",
                glyph: Theme.glyph.forward,
                action: () => view.runJavaScript("window.__isla?.forward()")
            },
            {
                text: "Reload",
                glyph: Theme.glyph.reload,
                action: act(WebEngineView.Reload)
            }
        ];
    }

    ContextMenu {
        id: menu

        panelWidth: 264
        zoom: root.zoom
        // The page takes the keyboard back once the menu is gone.
        onClosed: root.view.forceActiveFocus()
    }
}
