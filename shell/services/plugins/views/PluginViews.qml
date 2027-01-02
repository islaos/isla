pragma Singleton

// Which plugin view the island shows, on which monitor, and whether it came up by itself.
import QtQuick
import Quickshell
import qs.services.island
import qs.services.plugins.registry
import qs.services.state

// One app view at a time (IslaState.closeApps), plugin views included.
Singleton {
    id: root

    // "<plugin>/<id>" of the open view and its monitor, "" when closed.
    property string name: ""
    property string screen: ""
    // It came up by itself: no keyboard, and it leaves after a while.
    property bool raised: false
    // The pointer is on it, which holds a raised view.
    property bool held: false
    readonly property var view: PluginRegistry.views.find(v => v.name === name) ?? null

    function show(next, asked) {
        if (!PluginRegistry.views.some(v => v.name === next))
            return false;
        const where = IslaState.targetScreen("");
        IslaState.closeApps("plugin");
        held = false;
        raised = !asked;
        screen = where;
        name = next;
        return true;
    }

    function open(next) {
        return show(next, true);
    }

    // Only over a resting island, with no app open on any monitor, and never
    // in do not disturb.
    function raise(next) {
        const deck = Decks.focused();
        if (IslaState.dnd || !deck || !deck.temps.passive || deck.moving || Decks.all.some(d => d.appOpen))
            return false;
        return show(next, false);
    }

    // The user took a raised view: from here on it is a normal one.
    function engage() {
        raised = false;
    }

    function close() {
        name = "";
        screen = "";
        raised = false;
    }

    Timer {
        interval: 20000
        running: root.raised && !root.held
        onTriggered: root.close()
    }

    Connections {
        target: IslaState

        function onAppsClosing(keep) {
            if (keep !== "plugin")
                root.close();
        }
    }

    Connections {
        target: PluginRegistry

        function onViewsChanged() {
            if (root.name !== "" && root.view === null)
                root.close();
        }
    }
}
