pragma Singleton

// Home's widgets as saved (IslaState.hubLayout), the ones drawn now, and every change to them with its undo.
import QtQuick
import Quickshell
import qs.panel.home
import qs.services.state
import "layout.js" as Layout
import "store.js" as Store

Singleton {
    id: root

    // A corrupted value reads as no layout; it is replaced only by an edit.
    readonly property var saved: Store.parse(IslaState.hubLayout) ?? Store.first(IslaState.hubGlancesHidden)
    readonly property var parts: Store.split(saved, w => Layout.dim(Widgets.specs, w) !== null)
    readonly property var shown: Layout.compact(Widgets.specs, parts.shown, "")
    property var history: []
    // Counts the changes and undos, so an Undo note knows whether its change is still the last.
    property int serial: 0

    function write(widgets) {
        history = history.slice(-29).concat([saved]);
        serial++;
        IslaState.setIslandPref("hubLayout", widgets);
    }

    // `next` is the drawn widgets after a change.
    function commit(next) {
        if (next && JSON.stringify(next) !== JSON.stringify(shown))
            write(Store.pack(next, parts.kept));
    }

    function undo() {
        if (history.length === 0)
            return false;
        const last = history[history.length - 1];
        history = history.slice(0, -1);
        serial++;
        IslaState.setIslandPref("hubLayout", Store.pack(last, []));
        return true;
    }

    function reset() {
        write(Store.pack(Store.first(IslaState.hubGlancesHidden), []));
    }
}
