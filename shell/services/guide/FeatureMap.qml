// The feature id to call map behind FeatureActions: one entry per feature of the registry (features.js), each the same service call its key or IPC makes. `host` is the FeatureActions singleton, which owns the shared helpers (control, wallpaper, glance, screen).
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

QtObject {
    required property var host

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
            wallpaper: s => host.control(s, "wallpaper"),
            shaders: s => host.wallpaper(s, "shaders"),
            videos: s => host.wallpaper(s, "videos"),
            workshop: s => host.control(s, "workshop"),
            wallhaven: s => host.control(s, "wallhaven"),
            dark: () => ThemePalette.toggle(),
            appearance: s => SettingsApp.open(s, "appearance"),
            keyboard: s => SettingsApp.open(s, "keyboard"),
            control: s => host.control(s, "front"),
            sound: s => host.control(s, "sound"),
            network: s => host.control(s, "network"),
            bluetooth: s => host.control(s, "bluetooth"),
            display: s => host.control(s, "display"),
            displays: s => SettingsApp.open(s, "displays"),
            "media-keys": s => host.control(s, "sound"),
            night: () => NightLight.toggle(),
            "monitors-off": () => Screens.monitorsOff(),
            "power-mode": s => host.control(s, "power"),
            awake: s => host.control(s, "power"),
            game: () => GameMode.toggle(),
            inuse: s => host.control(s, "front"),
            // Super+M's: without the sampler it opens nothing.
            system: s => SystemActions.toggle(Decks.deck(s)),
            vpn: s => host.glance(s, "vpn"),
            tailscale: s => host.glance(s, "tailscale"),
            focus: s => host.glance(s, "focus"),
            "focus-settings": s => SettingsApp.open(s, "focus"),
            nixos: s => host.glance(s, "nixos"),
            location: s => SettingsApp.open(s, "location"),
            privacy: s => SettingsApp.open(s, "privacy"),
            lock: () => Session.lock(),
            lockidle: s => SettingsApp.open(s, "lockidle"),
            suspend: () => Session.suspend(),
            logout: s => Session.ask("logout", s),
            reboot: s => Session.ask("reboot", s),
            poweroff: s => Session.ask("poweroff", s),
            features: s => Guide.open(s, ""),
            panel: s => host.screen(s, "panel"),
            notifications: s => host.screen(s, "notifications"),
            "clear-notifications": () => Decks.clearNotifications(),
            dnd: () => IslaState.toggleDnd(),
            timer: s => host.glance(s, "timer"),
            weather: s => host.glance(s, "weather"),
            media: s => host.glance(s, "media"),
            lyrics: s => host.glance(s, "lyrics"),
            agents: s => host.glance(s, "agents"),
            notes: s => host.glance(s, "notes"),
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
}
