pragma Singleton

// Focus's app block: while the block is up, a window of a blocked app is closed the moment it opens (and every open one when the block goes up), with a short temporary glance saying so.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.island
import qs.services.state
import qs.services.system
import "../i18n/fill.js" as Fill

// Apps are matched by Hyprland window class, case folded, against the
// status' effective `apps`. Closing is Hyprland's close (the app may ask
// to save, as with any close). The note is a temp "focusblock:<n>" on the
// focused island, or an ear beside it while that island is busy; a newer
// one replaces it. start() at shell start, so the hooks are live.
Singleton {
    id: root

    property int serial: 0

    function start() {
        if (Focus.active)
            sweepSoon.restart();
    }

    function close(address) {
        const bare = String(address).replace(/^0x/, "");
        if (/^[0-9a-f]+$/i.test(bare))
            Hyprland.dispatch('hl.dsp.window.close({ window = "address:0x' + bare + '" })'); // i18n: not text
    }

    // A window opened: closed when its class is blocked.
    function opened(address, cls) {
        const app = Focus.blockedApp(cls);
        if (!app)
            return;
        close(address);
        tell(app);
    }

    // Every open window of a blocked app, closed at once.
    function sweep() {
        let first = null;
        for (const t of Hyprland.toplevels.values) {
            const app = Focus.blockedApp(Windows.classOf(t));
            if (!app)
                continue;
            close(t.address);
            first = first ?? app;
        }
        if (first)
            tell(first);
    }

    function tell(app) {
        const deck = Decks.focused();
        if (!deck)
            return;
        for (const d of Decks.all)
            for (const t of d.temps.list)
                if (t.id === "focusblock")
                    d.temps.gone(t.key);
        serial++;
        const until = Focus.windowEnd;
        deck.temps.announce({
            key: "focusblock:" + serial,
            id: "focusblock",
            kind: "temp",
            data: {
                name: app.name,
                until: until
            },
            dwell: 5000,
            spoken: Fill.fill(qsTrId("focus.focusGuard.isBlockedUntil"), [app.name, until])
        }, {
            key: "focusblock",
            glyph: Theme.glyph.focus,
            icon: "",
            title: qsTrId("focus.focusGuard.isBlocked").arg(app.name),
            open: () => deck.open({
                    key: "focus",
                    id: "focus",
                    kind: "glance",
                    data: null
                })
        });
    }

    Connections {
        target: Hyprland
        enabled: Focus.active && Focus.apps.length > 0

        function onRawEvent(event) {
            if (event.name !== "openwindow")
                return;
            const [address, , cls] = event.parse(4);
            root.opened(address, cls);
        }
    }

    // The block went up, or an app joined it: what is open goes too.
    Connections {
        target: Focus

        function onActiveChanged() {
            if (Focus.active)
                sweepSoon.restart();
        }

        function onAppsChanged() {
            if (Focus.active)
                sweepSoon.restart();
        }
    }

    // Hyprland's window list is refreshed first; its classes come back a
    // moment later.
    Timer {
        id: sweepSoon

        interval: 400
        onRunningChanged: if (running)
            Hyprland.refreshToplevels()
        onTriggered: root.sweep()
    }
}
