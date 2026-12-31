pragma Singleton

// Finds and raises an app's window from a loose name (tray items, notifications, players).

import QtQuick
import Quickshell
import Quickshell.Hyprland
import "windows"

// Finding and raising an app's window by name, for things that know an app
// only by a loose name: tray items, notifications, media players.
//
// Matching mirrors isla-launch: a window's class (its Wayland app
// id) compared case-insensitively with the names, the desktop entries they
// resolve to, and those entries' StartupWMClass.
WindowMatch {
    id: root

    // The special workspace each monitor shows, by monitor name ("" for
    // none), from Hyprland's activespecial events; a monitor with no event
    // since the shell started reads the `hyprctl monitors` taken at start.
    property var specialShown: ({})

    // Called once at shell start, so it hears activespecial from then on
    // (singletons load on first use), and reads every monitor's shown
    // special workspace once.
    function start() {
        Hyprland.refreshMonitors();
    }

    function specialOn(monitor) {
        if (monitor.name in specialShown)
            return specialShown[monitor.name];
        const ipc = monitor.lastIpcObject;
        return ipc && ipc.specialWorkspace ? String(ipc.specialWorkspace.name ?? "") : "";
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name !== "activespecial")
                return;
            const [name, monitor] = event.parse(2);
            root.specialShown = Object.assign({}, root.specialShown, {
                [monitor]: name
            });
        }
    }

    // Brings the window to the focused workspace if it was minimized (the
    // special:minimized workspace), then focuses it; with the minimized
    // windows shown (Super+Tab) on that monitor, they hide again, as
    // host config's hypr-minimize-toggle does on Super+D.
    function focus(toplevel) {
        const raw = String(toplevel.address);
        const address = "address:" + (raw.startsWith("0x") ? raw : "0x" + raw);
        const ws = toplevel.workspace;
        if (ws && ws.name === "special:minimized") {
            const monitor = Hyprland.focusedMonitor;
            const target = monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1;
            Hyprland.dispatch('hl.dsp.window.move({ workspace = "' + target + '", follow = false, window = "' + address + '" })'); // i18n: not text
            if (monitor && specialOn(monitor) === "special:minimized")
                Hyprland.dispatch('hl.dsp.workspace.toggle_special("minimized")');
        }
        Hyprland.dispatch('hl.dsp.focus({ window = "' + address + '" })'); // i18n: not text
    }

    function focusApp(labels) {
        const t = findWindow(namesFor(labels));
        if (t === null)
            return false;
        focus(t);
        return true;
    }

    // Left click on a tray item. Many apps (Chrome, Electron: Slack, Discord)
    // ignore Activate, so the click is judged by its effect: if no window
    // appeared or took focus shortly after, the app's own window is raised,
    // and failing that its menu opens. Menu-only items skip Activate.
    function activateTrayItem(item, openMenu) {
        const labels = [item.id, item.title, item.tooltipTitle];
        if (item.onlyMenu) {
            if (!focusApp(labels) && item.hasMenu)
                openMenu();
            return;
        }
        pendingTray.labels = labels;
        pendingTray.openMenu = item.hasMenu ? openMenu : null;
        pendingTray.active = Hyprland.activeToplevel;
        pendingTray.count = Hyprland.toplevels.values.length;
        item.activate();
        pendingTray.restart();
    }

    Timer {
        id: pendingTray

        property var labels: []
        property var openMenu: null
        property var active: null
        property int count: 0

        interval: 350
        onTriggered: {
            const reacted = Hyprland.activeToplevel !== active || Hyprland.toplevels.values.length !== count;
            if (!reacted && !root.focusApp(labels) && openMenu)
                openMenu();
            openMenu = null;
            active = null;
        }
    }
}
