pragma Singleton

// What each feature of the registry (features.js) runs when a row of the Features map, the Settings app's Features or a launcher result opens it: the same service call its key or IPC makes.
import QtQuick
import Quickshell
import qs.apps.calendar.live
import qs.glances.system
import qs.overview
import qs.services.annotate
import qs.services.capture
import qs.services.demo
import qs.services.display
import qs.services.island
import qs.services.palette
import qs.services.power
import qs.services.recorder
import qs.services.state
import qs.services.tools
import qs.services.wallpaper
import qs.switcher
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

    readonly property var actions: ({
            files: s => IslaState.openFiles(s),
            spotify: s => IslaState.openSpotify(s),
            calendar: s => IslaState.openCalendar(s, null),
            mail: s => IslaState.openMail(s, null),
            "mail-notifications": s => SettingsApp.open(s, "mail"),
            meeting: () => LiveCalendar.joinNow(),
            whatsapp: s => IslaState.openWebApp("whatsapp", s),
            slack: s => IslaState.openWebApp("slack", s),
            discord: s => IslaState.openWebApp("discord", s),
            telegram: s => IslaState.openWebApp("telegram", s),
            ytmusic: s => IslaState.openWebApp("ytmusic", s),
            settings: s => SettingsApp.open(s, ""),
            launcher: s => IslaState.openLauncher(s),
            calculator: s => IslaState.openLauncher(s, "calc"),
            emoji: s => IslaState.openLauncher(s, "emoji"),
            clipboard: s => IslaState.openLauncher(s, "clip"),
            capture: s => Capture.open(s, "screenshot"),
            "shot-monitor": s => Capture.shoot(s, "monitor"),
            "shot-window": s => Capture.shoot(s, "window"),
            // The bind's own call: a recording that runs stops.
            "record-region": () => Recorder.toggle("region", "last"),
            "record-monitor": () => Recorder.toggle("monitor", "last"),
            annotate: s => Annotate.open(s, ""),
            color: () => ScreenColor.pick(),
            text: () => ScreenText.grab(),
            overview: () => Overview.open(),
            switcher: () => Switcher.step(1),
            wallpaper: s => root.control(s, "wallpaper"),
            shaders: s => root.wallpaper(s, "shaders"),
            videos: s => root.wallpaper(s, "videos"),
            workshop: s => root.control(s, "workshop"),
            wallhaven: s => root.control(s, "wallhaven"),
            dark: () => ThemePalette.toggle(),
            appearance: s => SettingsApp.open(s, "appearance"),
            keyboard: s => SettingsApp.open(s, "keyboard"),
            control: s => root.control(s, "front"),
            sound: s => root.control(s, "sound"),
            network: s => root.control(s, "network"),
            bluetooth: s => root.control(s, "bluetooth"),
            display: s => root.control(s, "display"),
            displays: s => SettingsApp.open(s, "displays"),
            "media-keys": s => root.control(s, "sound"),
            night: () => NightLight.toggle(),
            "monitors-off": () => Screens.monitorsOff(),
            "power-mode": s => root.control(s, "power"),
            awake: s => root.control(s, "power"),
            game: () => GameMode.toggle(),
            inuse: s => root.control(s, "front"),
            // Super+M's: without the sampler it opens nothing.
            system: s => SystemActions.toggle(Decks.deck(s)),
            vpn: s => root.glance(s, "vpn"),
            tailscale: s => root.glance(s, "tailscale"),
            focus: s => root.glance(s, "focus"),
            "focus-settings": s => SettingsApp.open(s, "focus"),
            nixos: s => root.glance(s, "nixos"),
            location: s => SettingsApp.open(s, "location"),
            privacy: s => SettingsApp.open(s, "privacy"),
            lock: () => Session.lock(),
            lockidle: s => SettingsApp.open(s, "lockidle"),
            suspend: () => Session.suspend(),
            logout: s => Session.ask("logout", s),
            reboot: s => Session.ask("reboot", s),
            poweroff: s => Session.ask("poweroff", s),
            features: s => Guide.open(s, ""),
            panel: s => root.screen(s, "panel"),
            notifications: s => root.screen(s, "notifications"),
            "clear-notifications": () => Decks.clearNotifications(),
            dnd: () => IslaState.toggleDnd(),
            timer: s => root.glance(s, "timer"),
            weather: s => root.glance(s, "weather"),
            media: s => root.glance(s, "media"),
            lyrics: s => root.glance(s, "lyrics"),
            agents: s => root.glance(s, "agents"),
            notes: s => root.glance(s, "notes"),
            glances: s => Decks.deck(s)?.step(1),
            bubbles: () => Decks.detach(),
            "quick-actions": () => Decks.menu(),
            edit: s => Decks.deck(s)?.edit.enter(),
            pin: s => {
                IslaState.togglePinned();
                Decks.deck(s)?.home.pinHere();
            },
            size: s => SettingsApp.open(s, "island"),
            demo: () => Demo.toggle(),
            island: s => SettingsApp.open(s, "island")
        })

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
        const e = Registry.byId(id);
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
