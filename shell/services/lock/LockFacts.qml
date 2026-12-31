pragma Singleton

// What the island lets the lock screen show, from the file it keeps for it (LockFactsFile): how many notifications wait, and the weather line.
import QtQuick
import Quickshell
import Quickshell.Io

// $XDG_RUNTIME_DIR/isla-lock.json, followed through inotify, so a
// notification that arrives while locked updates the count with no
// polling. Only a count and the weather's glyph and line ever come in:
// the island writes no notification content there. No file (the island
// is not running): no count and no weather line.
Singleton {
    id: root

    property int hidden: 0
    property string weatherGlyph: ""
    property string weatherText: ""

    function read(text) {
        let facts = {};
        try {
            facts = JSON.parse(text) ?? {};
        } catch (e) {
            facts = {};
        }
        hidden = Number.isInteger(facts.hidden) && facts.hidden > 0 ? facts.hidden : 0;
        weatherGlyph = String(facts.weather?.glyph ?? "");
        weatherText = String(facts.weather?.text ?? "");
    }

    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/isla-lock.json" // i18n: not text
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.read(text())
        onLoadFailed: root.read("")
    }
}
