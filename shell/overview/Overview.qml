pragma Singleton

// The workspace overview's state: open on the focused monitor, the keyboard's cell, going to a workspace or window, moving a window, and every way it closes.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.modal
import qs.services.state
import qs.services.system
import "overview.js" as Plan

// Super+grave (modules/hyprland.lua, the custom event "isla-overview
// toggle" on Hyprland's socket, so no process starts per press) or the
// isla-overview IPC target toggles it. It shows on the focused monitor:
// one section per monitor, each a grid of that monitor's workspaces.
// Every way out drops the overlay's keyboard: Esc, a click on a cell, a
// window or the scrim, the overlay losing the keyboard, a pairing card or
// the countdown coming up, and a monitor going away. Hyprland refuses to
// focus a window while an exclusive layer holds the keyboard, so going
// somewhere waits until the overlay lets it go (`holdsKeys`), or `settle`
// at most.
Singleton {
    id: root

    property bool shown: false
    // The monitor the overlay shows on: the focused one when opened.
    property string screen: ""
    // Every HyprlandMonitor, left to right, which lays out each monitor's
    // card before it opens; and the same list at open, which builds the
    // grid, cleared once hidden.
    readonly property var arranged: Hyprland.monitors.values.slice().sort((a, b) => a.x - b.x || a.y - b.y)
    property var monitors: []
    // The output names at open: one of them going away closes it.
    property var screens: []
    // The keyboard's cell (a HyprlandWorkspace), and whether a key moved
    // it there (its focus ring shows only then).
    property var selected: null
    property bool keyed: false
    // The overlay holds the keyboard (OverviewKeys), and what runs once it
    // lets go.
    property bool holdsKeys: false
    property var pending: null

    // The overlay's QQuickWindow by monitor, and when open() last ran
    // (Date.now()), for the dev frame timing (isladevframes).
    property var overlays: ({})
    property double openedAt: 0

    function register(screenName, window) {
        overlays = Object.assign({}, overlays, {
            [screenName]: window
        });
    }

    function toggle() {
        if (shown)
            close();
        else
            open();
    }

    function open() {
        if (shown || Modal.up)
            return;
        openedAt = Date.now();
        // Every window's place, read afresh: the tiles capture only once
        // it has come (WindowPlaces.ready).
        WindowPlaces.clear();
        WindowPlaces.fetch();
        monitors = arranged;
        screens = Quickshell.screens.map(s => s.name);
        const focused = Hyprland.focusedWorkspace;
        selected = focused && focused.id > 0 ? focused : null;
        keyed = false;
        screen = IslaState.targetScreen("");
        shown = true;
    }

    function close() {
        shown = false;
    }

    // The overlay finished hiding (OverviewWindow): the grid goes.
    function hidden() {
        if (!shown)
            clear();
    }

    function clear() {
        monitors = [];
        screens = [];
        selected = null;
        keyed = false;
        WindowPlaces.clear();
    }

    // Every workspace's place in the card, for the arrow keys.
    function places() {
        const all = Hyprland.workspaces.values;
        return Plan.places(monitors.map(m => Plan.workspacesOf(all, m)));
    }

    // An arrow (dx, dy) or Tab (dx) moves the keyboard's cell.
    function step(dx, dy) {
        const list = places();
        const at = list.findIndex(p => p.workspace === selected);
        const to = Plan.walk(list, at, dx, dy);
        if (to >= 0)
            selected = list[to].workspace;
        keyed = true;
    }

    // Enter: the keyboard's cell.
    function commit() {
        if (selected)
            go(selected);
        else
            close();
    }

    function go(workspace) {
        const id = workspace.id;
        later(() => Hyprland.dispatch('hl.dsp.focus({ workspace = "' + id + '" })'));
    }

    // A click on a window: it takes focus, on its workspace.
    function focus(toplevel) {
        later(() => {
            if (Hyprland.toplevels.values.includes(toplevel))
                Windows.focus(toplevel);
        });
    }

    // A window dropped on another workspace's cell moves there, and the
    // overview stays; the places are read again once Hyprland has laid
    // them out. Only while it shows: a drag that outlived Esc or a card
    // moves nothing.
    function move(toplevel, workspace) {
        if (!shown || !toplevel || !workspace || toplevel.workspace === workspace)
            return;
        Hyprland.dispatch('hl.dsp.window.move({ workspace = "' + workspace.id + '", follow = false, window = "address:0x' + WindowPlaces.bare(toplevel.address) + '" })');
        refresh.restart();
    }

    function later(run) {
        if (!shown)
            return;
        close();
        pending = run;
        if (holdsKeys)
            settle.restart();
        else
            flush();
    }

    function flush() {
        settle.stop();
        const run = pending;
        pending = null;
        if (run)
            run();
    }

    onHoldsKeysChanged: if (!holdsKeys && pending !== null)
        flush()

    // A pairing card or the countdown wins, and so does a view a bind
    // opens on an island (the launcher, the Control center): the overview
    // closes under it, and that view gets the keyboard.
    Connections {
        target: Modal

        function onUpChanged() {
            if (Modal.up)
                root.close();
        }

        function onIslandKeys() {
            root.close();
        }
    }

    // A monitor going away closes it and drops the grid at once,
    // whatever order its overlay window is torn down in.
    Connections {
        target: Quickshell
        enabled: root.screens.length > 0

        function onScreensChanged() {
            const now = Quickshell.screens.map(s => s.name);
            if (root.screens.some(n => !now.includes(n))) {
                root.close();
                root.clear();
            }
        }
    }

    // Super+grave's event; and, while it shows, windows opening, closing
    // or moving: their places are read again (one request, on the event).
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "isla-overview toggle")
                root.toggle();
            else if (root.shown && ["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen"].includes(event.name))
                refresh.restart();
        }
    }

    Timer {
        id: refresh

        interval: 120
        onTriggered: if (root.shown)
            WindowPlaces.fetch()
    }

    Timer {
        id: settle

        interval: 250
        onTriggered: root.flush()
    }
}
