pragma Singleton

// Every widget Home can hold: each glance of the user's order, plus the apps and the notifications.
import QtQuick
import Quickshell
import qs.glances
import qs.glances.kit
import qs.panel.home.defs
import qs.services.state

Singleton {
    id: root

    readonly property GlanceDef apps: AppsDef {}
    readonly property GlanceDef notifications: NotificationsDef {}
    // The gallery's order; only the available ones can be drawn.
    readonly property var ids: ["notifications", "apps"].concat(IslaState.glanceOrder.filter(n => n !== "home"))
    // What layout.js needs of each widget that can be drawn now.
    readonly property var specs: {
        const all = {};
        for (const id of ids) {
            const d = def(id);
            if (d && d.available)
                all[id] = {
                    sizes: sizesOf(d),
                    wide: d.wideColumns
                };
        }
        return all;
    }

    // The sizes it can be drawn at. A plugin's list is its own code: unknown names are dropped, and none left means S and Wide.
    function sizesOf(d) {
        const own = d.widget ? ["S", "Wide", "Large"].filter(s => Array.from(d.sizes ?? []).includes(s)) : []; // i18n: not text
        return own.length > 0 ? own : ["S", "Wide"]; // i18n: not text
    }

    function def(id): GlanceDef {
        if (id === "apps")
            return apps;
        return id === "notifications" ? notifications : Glances.def(id);
    }
}
