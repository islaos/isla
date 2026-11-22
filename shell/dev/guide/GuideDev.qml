// Dev only (isladevguide): runs a Features row in either view as a click would, reports what is open on the island afterwards, and closes it all again, for tools/guide/rows.sh.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.overview
import qs.services.annotate
import qs.services.capture
import qs.services.demo
import qs.services.display
import qs.services.guide
import qs.services.island
import qs.services.palette
import qs.services.power
import qs.services.recorder
import qs.services.state
import qs.services.tools
import qs.services.wallpaper
import qs.switcher

// `click(screen, view, id)`: "map" opens the map there and runs the row
// through Guide (Enter's path); "settings" opens the Settings app at
// Features and emits the row's own `clicked` (the page's path). `state()`
// answers one flat JSON object; `reset(screen)` closes every view and
// tool a row may have opened.
IpcHandler {
    id: dev

    // The Control center page asked for last (ControlCenter.requested).
    property string controlPage: ""

    target: "isladevguide"

    function click(screen: string, view: string, id: string): string {
        controlPage = "";
        if (view === "map") {
            Guide.open(screen, "");
            Guide.select(id, true);
            Guide.run(id);
            return "ran";
        }
        SettingsApp.open(screen, "features");
        const row = find(rootOf(screen), id);
        if (!row)
            return "no row " + id;
        row.clicked();
        return "clicked";
    }

    function rootOf(screen) {
        let item = Decks.deck(screen)?.shape ?? null;
        while (item && item.parent)
            item = item.parent;
        return item;
    }

    // The Settings app's row for feature `id`: an item with an `entry`
    // of that id and a `clicked` signal.
    function find(item, id) {
        if (!item)
            return null;
        if (item.entry?.id === id && typeof item.clicked === "function")
            return item;
        for (const c of item.children) {
            const hit = find(c, id);
            if (hit)
                return hit;
        }
        return null;
    }

    function state(): string {
        return JSON.stringify(Object.assign(island(Decks.focused()), {
            launcher: IslaState.launcherOpen ? IslaState.launcherMode || "apps" : "",
            apps: ["spotify", "whatsapp", "files", "slack", "discord", "telegram", "ytmusic", "calendar"].filter(a => IslaState[a + "Screen"] !== ""),
            settings: SettingsApp.screen !== "" ? SettingsApp.page : "",
            overview: Overview.shown,
            switcher: Switcher.armed,
            guide: Guide.shown,
            tool: ToolRun.running,
            annotate: Annotate.active ? Annotate.stage : "",
            capture: Capture.active ? Capture.mode : "",
            recorder: Recorder.phase,
            session: Session.action,
            demo: Demo.active,
            dnd: IslaState.dnd,
            pinned: IslaState.pinned,
            night: NightLight.active,
            palette: ThemePalette.mode,
            game: GameMode.on,
            startKind: Wallpaper.startKind
        }));
    }

    // The focused island's part: its open view, card, edit mode, menu,
    // bubbles, carousel place and Control center page.
    function island(d) {
        if (!d)
            return {
                openView: "",
                openKey: "",
                edit: false,
                menu: false,
                bubbles: null,
                index: -1,
                control: ""
            };
        return {
            openView: d.openView,
            openKey: d.openKey,
            edit: d.edit.on,
            menu: d.menu.open,
            bubbles: d.bubbles.trace(),
            index: d.index,
            control: d.openView === "control" ? dev.controlPage : ""
        };
    }

    function reset(screen: string): string {
        Guide.close();
        Overview.close();
        Switcher.cancel();
        SettingsApp.close();
        IslaState.closeLauncher();
        IslaState.closeApps("");
        if (Annotate.active)
            Annotate.cancel();
        if (Recorder.phase !== "idle")
            Recorder.stop();
        if (Session.action !== "")
            Session.cancel();
        calm(Decks.deck(screen));
        controlPage = "";
        return "reset";
    }

    // The island back at rest on Home: no menu, edit mode, bubble or view.
    function calm(d) {
        if (!d)
            return;
        d.menu.hide();
        if (d.edit.on)
            d.edit.exit(false);
        for (const b of d.bubbles.list.slice())
            d.bubbles.merge(b.key, true);
        d.close("toggle");
        d.dismissLayer();
        d.jumpTo("home", 0);
    }

    readonly property Connections requests: Connections {
        target: ControlCenter

        function onRequested(screenName, page) {
            dev.controlPage = page;
        }
    }
}
