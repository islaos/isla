// The state isladevguide reports: what is open on the island and which tools and apps are running, as one flat JSON object.
import QtQuick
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

QtObject {
    function json(controlPage) {
        return JSON.stringify(Object.assign(island(Decks.focused(), controlPage), {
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
    function island(d, controlPage) {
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
            control: d.openView === "control" ? controlPage : ""
        };
    }
}
