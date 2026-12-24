pragma Singleton

// What each feature of the registry (features.js) runs when a row of the Features map, the Settings app's Features or a launcher result opens it: the same service call its key or IPC makes.
import QtQuick
import Quickshell
import qs.services.island
import qs.services.state
import qs.services.wallpaper
import "features.js" as Registry

// run(id, screen, from): `from` is the view the row was on ("guide",
// "settings" or "launcher"), which leaves first. A screen tool from the
// Settings app waits 320 ms for it to leave the screen (the launcher's
// ToolRun does the same, the map waits for its overlay), so its frozen
// copy never holds it. A launcher mode picked in the launcher switches it
// in place, as Super+V does on an open launcher: reopened, it would lose
// the window a pick pastes into. The ids here and in features.js are the
// same set (tools/guide/drift-check.mjs); `opens: false` features have
// none.
Singleton {
    id: root

    property var pending: null

    readonly property var actions: map.actions

    // The island's own layers (edit mode, a bubble, the quick actions, the
    // carousel): a view leaving clears its focus grab, which closes such a
    // layer, so they wait for it as the screen tools do.
    readonly property var layered: ["glances", "bubbles", "quick-actions", "edit"]
    // The launcher's own modes, by feature.
    readonly property var modes: ({
            calculator: "calc",
            emoji: "emoji",
            clipboard: "clip"
        })

    function run(id, screenName, from) {
        const e = Registry.byId(id, IslaState.featureView);
        const act = actions[id];
        if (!e || !act)
            return;
        if (from === "launcher" && id in modes) {
            IslaState.launcherMode = modes[id];
            return;
        }
        const s = IslaState.targetScreen(screenName);
        if (from === "settings")
            SettingsApp.dismiss();
        else if (from === "launcher" && !e.tool)
            IslaState.closeLauncher();
        const later = layered.includes(id) || from === "settings" && e.tool;
        if (later && from !== "guide") {
            pending = () => act(s);
            wait.restart();
        } else {
            act(s);
        }
    }

    // A Control center page on the island of `s` (an app there closes).
    function control(s, page) {
        ControlCenter.open(Decks.deck(s), page);
    }

    // The Wallpaper page, opened on one of its sources.
    function wallpaper(s, kind) {
        Wallpaper.startKind = kind;
        control(s, "wallpaper");
    }

    // A glance's card on the island of `s`, as the panel's tiles open it.
    function glance(s, name) {
        const d = Decks.deck(s);
        if (!d)
            return;
        if (d.appOpen)
            IslaState.closeApps("");
        d.open({
            key: name,
            id: name,
            kind: "glance",
            data: null
        });
    }

    // A screen of the island of `s`: "panel" or "notifications".
    function screen(s, view) {
        const d = Decks.deck(s);
        if (!d)
            return;
        if (d.appOpen)
            IslaState.closeApps("");
        d.openScreen(view);
    }

    // Pin expanded pill, on the island of `s`.
    function pin(s) {
        IslaState.togglePinned();
        Decks.deck(s)?.home.pinHere();
    }

    FeatureMap {
        id: map

        host: root
    }

    Timer {
        id: wait

        interval: 320
        onTriggered: {
            const fn = root.pending;
            root.pending = null;
            if (fn)
                fn();
        }
    }
}
