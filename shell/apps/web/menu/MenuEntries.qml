// The entries of the page's context menu: spelling, link, image, edit, selection and page rows built from a request.
import QtQuick
import QtWebEngine
import qs.services.state

// Pure builders for PageMenu: each returns the rows its ContextMenu shows
// and runs them through the page's web actions. Links leave through
// `openExternally`.
QtObject {
    id: root

    required property WebEngineView view

    readonly property int maxSuggestions: 5

    // A link to hand to the default browser.
    signal openExternally(string url)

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
}
