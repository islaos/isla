// The monitors as Hyprland last reported them, with their rates, scales and resolutions.
import QtQuick
import Quickshell.Hyprland
import qs.services.display
import "monitors.js" as Rules
import "monitor-scale.js" as Scale

Item {
    id: list

    property var io: null

    // The monitors as `hyprctl -j monitors` last answered, read on refresh()
    // and after every change (Quickshell's lastIpcObject updates without
    // notifying, so the rows would keep the old scale). Until the first
    // answer, Quickshell's own copy of that same answer (`seeded`: modes,
    // positions, scale, refresh rate), so Displays lays out whole on its
    // first open and the read only corrects it, never pushes it down.
    property var readBack: []
    readonly property var seeded: Hyprland.monitors.values.map(m => m.lastIpcObject).filter(o => o && typeof o.name === "string" && typeof o.width === "number" && !o.disabled).map(o => Screens.withModes(o))
    readonly property var monitors: readBack.length > 0 ? readBack : seeded

    function refresh() {
        io.read(all => {
            if (all.length > 0)
                list.readBack = all;
        });
        Hyprland.refreshMonitors();
    }

    function find(name) {
        return monitors.find(m => m.name === name) ?? null;
    }

    function rates(name) {
        const m = find(name);
        return m ? Rules.rates(m, 4) : [];
    }

    function scales(name) {
        const m = find(name);
        return m ? Scale.scales(m) : [];
    }

    // [{ key: "2560x1440", w, h, native }], largest first.
    function resolutions(name) {
        const m = find(name);
        return m ? Rules.resolutions(m) : [];
    }
}
