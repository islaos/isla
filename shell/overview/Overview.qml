pragma Singleton

// The workspace overview's state: open on the focused monitor, the keyboard's cell, going to a workspace or window, moving a window, and every way it closes.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.overview.events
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
    // The overlay holds the keyboard (OverviewKeys); what waits for it to let go is OverviewDefer's.
    property bool holdsKeys: false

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
        defer.later(() => Hyprland.dispatch('hl.dsp.focus({ workspace = "' + id + '" })')); // i18n: not text
    }

    // A click on a window: it takes focus, on its workspace.
    function focus(toplevel) {
        defer.later(() => {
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
        Hyprland.dispatch('hl.dsp.window.move({ workspace = "' + workspace.id + '", follow = false, window = "address:0x' + WindowPlaces.bare(toplevel.address) + '" })'); // i18n: not text
        refresh.restart();
    }

    OverviewEvents {
        ov: root
    }

    OverviewDefer {
        id: defer

        ov: root
    }

    function scheduleRefresh() {
        refresh.restart();
    }

    Timer {
        id: refresh

        interval: 120
        onTriggered: if (root.shown)
            WindowPlaces.fetch()
    }
}
