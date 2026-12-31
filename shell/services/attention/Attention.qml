pragma Singleton

// Windows that ask for attention (Hyprland's urgent event), the latest first, and the one a monitor's workspace flash names.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.desktop
import "../text/names.js" as Clean

// Event driven: Hyprland emits `urgent>>ADDRESS` when a window asks for
// attention (an xdg-activation request it does not grant, an X11 urgency
// hint), and Quickshell marks the HyprlandToplevel and its workspace
// urgent. What clears it is Quickshell's rule, kept as is: the window
// taking focus, or its workspace becoming the focused one (which clears
// every window on it). A window on the focused workspace is cleared as it
// asks, so it never raises an alert. `raised` tells the islands to flash.
Singleton {
    id: root

    // HyprlandToplevels that asked, the latest first; ones no longer
    // urgent are skipped by `on` and dropped at the next prune.
    property var windows: []

    signal raised(var toplevel)

    // The latest window still asking for attention on a workspace of
    // `monitor` (a HyprlandMonitor), or null.
    function on(monitor) {
        return windows.find(t => t.urgent && t.workspace !== null && t.workspace.monitor === monitor) ?? null;
    }

    // A window's app, {app, icon}, from its class.
    function named(t) {
        const id = !t ? "" : t.wayland ? t.wayland.appId : String(t.lastIpcObject?.class ?? "");
        return AppIcons.forClass(id);
    }

    // Who asks: the app, or with no app id the window's title, or "A
    // window". Both are the window's own words, so they are made safe
    // (services/text); `phrase` isolates it in "{name} asks for attention".
    function name(t) {
        const app = named(t).app || (t ? String(t.title ?? "") : "");
        return Clean.safe(app, qsTrId("attention.attention.aWindow"));
    }

    function phrase(t) {
        return qsTrId("attention.attention.asksForAttention").arg("\u2068" + name(t) + "\u2069");
    }

    function bare(address) {
        return String(address).toLowerCase().replace(/^0x/, "").replace(/^0+/, "");
    }

    function asked(address) {
        const a = bare(address);
        const t = Hyprland.toplevels.values.find(w => bare(w.address) === a) ?? null;
        if (t === null || !t.urgent)
            return;
        prune();
        windows = [t].concat(windows.filter(w => w !== t));
        raised(t);
    }

    // Closed and no longer urgent windows leave the list.
    function prune() {
        const live = Hyprland.toplevels.values;
        const keep = windows.filter(w => live.includes(w) && w.urgent);
        if (keep.length !== windows.length)
            windows = keep;
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "urgent")
                root.asked(event.data);
        }
    }

    Connections {
        target: Hyprland.toplevels
        enabled: root.windows.length > 0

        function onValuesChanged() {
            root.prune();
        }
    }
}
