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
                text: qsTrId("web.menuEntries.openLinkInBrowser"),
                glyph: Theme.glyph.openInNew,
                action: () => openExternally(url)
            },
            {
                text: qsTrId("web.menuEntries.copyLinkAddress"),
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
                text: qsTrId("web.menuEntries.copyImage"),
                glyph: Theme.glyph.image,
                action: act(WebEngineView.CopyImageToClipboard)
            },
            {
                text: qsTrId("web.menuEntries.copyImageAddress"),
                glyph: Theme.glyph.link,
                action: act(WebEngineView.CopyImageUrlToClipboard)
            },
            {
                text: qsTrId("web.menuEntries.saveImageToDownloads"),
                glyph: Theme.glyph.download,
                action: act(WebEngineView.DownloadImageToDisk)
            }
        ];
    }

    // A text field: each entry is enabled when the page says it can.
    // Shortcuts are spelled as the Desk's menus spell them.
    function editEntries(flags) {
        const rows = [[qsTrId("web.menuEntries.undo"), Theme.glyph.undo, "Ctrl Z", ContextMenuRequest.CanUndo, WebEngineView.Undo], [qsTrId("web.menuEntries.redo"), Theme.glyph.redo, "Ctrl Shift Z", ContextMenuRequest.CanRedo, WebEngineView.Redo], null, [qsTrId("web.menuEntries.cut"), Theme.glyph.cut, "Ctrl X", ContextMenuRequest.CanCut, WebEngineView.Cut], [qsTrId("web.menuEntries.copy"), Theme.glyph.copy, "Ctrl C", ContextMenuRequest.CanCopy, WebEngineView.Copy], [qsTrId("web.menuEntries.paste"), Theme.glyph.paste, "Ctrl V", ContextMenuRequest.CanPaste, WebEngineView.Paste], [qsTrId("web.menuEntries.pasteAsPlainText"), Theme.glyph.pastePlain, "Ctrl Shift V", ContextMenuRequest.CanPaste, WebEngineView.PasteAndMatchStyle], [qsTrId("web.menuEntries.selectAll"), Theme.glyph.selectAll, "Ctrl A", ContextMenuRequest.CanSelectAll, WebEngineView.SelectAll]]; // i18n: not text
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
                text: qsTrId("web.menuEntries.copy"),
                glyph: Theme.glyph.copy,
                action: act(WebEngineView.Copy),
                shortcut: "Ctrl C" // i18n: not text
            },
            {
                text: qsTrId("web.menuEntries.searchTheWeb"),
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
                text: qsTrId("web.menuEntries.back"),
                glyph: Theme.glyph.back,
                action: () => view.runJavaScript("window.__isla?.back()")
            },
            {
                text: qsTrId("web.menuEntries.forward"),
                glyph: Theme.glyph.forward,
                action: () => view.runJavaScript("window.__isla?.forward()")
            },
            {
                text: qsTrId("web.menuEntries.reload"),
                glyph: Theme.glyph.reload,
                action: act(WebEngineView.Reload)
            }
        ];
    }
}
