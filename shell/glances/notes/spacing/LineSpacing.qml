pragma Singleton

// The Scratchpad's Isla.Text components (NoteLineHeight, NoteRawText), compiled once when the first note shows; without the module, one warning, the font's own spacing and TextEdit's own text.
import QtQuick
import Quickshell

// Nothing imports Isla.Text by name but NoteLineHeight.qml and
// NoteRawText.qml, loaded here by URL: a shell whose QML_IMPORT_PATH
// lacks isla-native's Text module still loads; the note then keeps the
// font's line spacing, and saves TextEdit's `text`, which turns a no-break
// space into a space and U+2028 into a line break once edited.
Singleton {
    id: root

    property Component line: null
    property Component raw: null
    readonly property bool ok: line !== null && line.status === Component.Ready && raw !== null && raw.status === Component.Ready

    function load() {
        if (line !== null)
            return;
        line = Qt.createComponent(Qt.resolvedUrl("NoteLineHeight.qml"), Component.PreferSynchronous, root);
        raw = Qt.createComponent(Qt.resolvedUrl("NoteRawText.qml"), Component.PreferSynchronous, root);
        if (ok)
            return;
        const bad = line.status !== Component.Ready ? line : raw;
        console.warn("isla: the Scratchpad keeps the font's line spacing and folds no-break spaces (" + (bad === line ? "NoteLineHeight" : "NoteRawText") + " did not load): " + bad.errorString().trim()); // i18n: not text
    }

    // Both made on `parent` for TextEdit `edit`; the raw reader, or null.
    function attach(parent: Item, edit: TextEdit): var {
        load();
        if (!ok)
            return null;
        line.createObject(parent, {
            document: edit.textDocument,
            percent: 160
        });
        return raw.createObject(parent, {
            document: edit.textDocument
        });
    }
}
