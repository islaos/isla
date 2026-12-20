//@ pragma UseQApplication
// Isla's entrypoint: the per-monitor islands and their scrims, the helpers' starts, Keep awake's idle inhibitor, night light, the wallpaper layers, the lock screen's facts, the polkit dialog, the overlays (window switcher, workspace overview, Features map), a recording found again and its region's corners, and the IPC handlers (IslaIpc, PowerIpc, DisplayIpc, SystemIpc, ThemeIpc, WallpaperIpc, NotificationsIpc, SettingsIpc, ToolsIpc, PolkitIpc, AnnotateIpc, CaptureIpc, ViewerIpc, YouTubeMusicIpc, WallhavenIpc, WorkshopIpc, RecorderIpc, NotesIpc, GuideIpc).
//
// The WhatsApp view is a WebEngineView: Quickshell has to prepare
// QtWebEngine before it creates the app (needs the patched build, see
// quickshell-webengine.patch). Chromium flags:
// - preferredColorScheme=0: pages see prefers-color-scheme: dark, so
//   WhatsApp's "System default" theme is the dark one the island restyles.
// - SharedArrayBuffer: WhatsApp gates calling on it, and its page is not
//   cross-origin isolated, so Chromium would not expose it otherwise.
// - smooth scrolling: QtWebEngine turns Chromium's animated wheel
//   scrolling off by default, which makes every page jump line by line.
//@ pragma UseWebEngine
//@ pragma Env QTWEBENGINE_CHROMIUM_FLAGS = --blink-settings=preferredColorScheme=0 --enable-features=SharedArrayBuffer --enable-smooth-scrolling
// WhatsApp and Slack file dialogs open Isla Files' own pickers; only a
// missing isla-files falls back to the desktop's dialog (through
// xdg-desktop-portal) instead of Qt's light widget dialog. Nothing else in
// the island draws platform widgets.
//@ pragma Env QT_QPA_PLATFORMTHEME = xdgdesktopportal
// Animations follow each monitor's frames, which takes Qt Quick's threaded
// render loop: the basic one advances animations on a 16 ms timer, 60 fps
// on any monitor. Qt picks basic on NVIDIA under a desktop session
// (qtwayland blacklists threaded GL there for QTBUG-95817, a resize
// freeze), so the loop is forced; docs/qt.md has the measurements, and each
// island logs its rate at start (pill/island/FrameRateCheck).
//@ pragma Env QSG_RENDER_LOOP = threaded
// With more than one window exposed (an island per monitor), the threaded
// loop's default animation driver stops ticking on vsync and falls back to
// one timer at the primary screen's refresh rate, read once at startup: 60
// fps for good if the shell starts before the monitors reach their mode,
// judder on every other monitor. The simple driver advances on wall time
// in each window's own frame. Its cost: while anything runs on Qt's
// animation timer, every exposed window (each island, each wallpaper)
// draws every frame at its rate; long-running loops therefore step on
// their own window only (Isla.Wave, docs/qt.md "The animation driver").
//@ pragma Env QSG_USE_SIMPLE_ANIMATION_DRIVER = 1
// App icons come from the Isla icon theme (../isla-icons, installed by Home
// Manager), whatever theme the platform plugin would report.
//@ pragma IconTheme Isla

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.appearance
import qs.apps.calendar
import qs.apps.calendar.live
import qs.apps.calendar.notify
import qs.apps.files
import qs.apps.mail
import qs.apps.mail.notify
import qs.apps.settings
import qs.apps.viewer
import qs.apps.ytmusic
import qs.notifications
import qs.dev
import qs.glances.system
import qs.guide
import qs.overview
import qs.glances.notes
import qs.pill
import qs.polkit
import qs.scrim
import qs.capture
import qs.services.annotate
import qs.services.capture
import qs.services.bluetooth
import qs.services.display
import qs.services.focus
import qs.services.island
import qs.services.keyboard
import qs.services.monitors
import qs.services.palette
import qs.services.polkit
import qs.services.guide
import qs.services.power
import qs.services.tools
import qs.services.recorder
import qs.switcher
import qs.services.wallpaper
import qs.wallhaven
import qs.wallpaper
import qs.workshop

// Island shell: a Dynamic Island style pill at the top of every monitor that
// is both the status bar and the app launcher.
ShellRoot {
    // The Files core runs all session: it answers the file manager and
    // file chooser D-Bus names even while no Files view is open. So does
    // the calendar: its helper, the live meeting and its banners, and Mail:
    // its helper (the Home badge, the banners) and its banners. And the
    // Bluetooth pairing agent (isla-system), registered before any pairing.
    // Game mode puts back what a previous run left changed, then follows
    // GameMode's games (through the same helper). The window switcher's
    // focus history is kept from the start.
    // Night light keeps its schedule from the start (hyprsunset runs
    // only while the screen is warm). The palette writer, when Isla owns
    // the palette, writes from the start. A recording that outlived the
    // last island (record.sh runs it apart) shows again. The screenshot
    // keys come back to Capture from their fallback. Focus closes a
    // blocked app's windows from the start.
    Component.onCompleted: {
        Files.start();
        CalendarStore.start();
        LiveCalendar.start();
        CalendarNotices.start();
        MailStore.start();
        MailNotices.start();
        Pairing.start();
        GameMode.start();
        Switcher.start();
        NightLight.start();
        FocusGuard.start();
        ThemePalette.start();
        Layouts.start();
        MonitorConfig.start();
        Recorder.attach();
        Capture.start();
    }

    // Dev only: test hooks for the sandbox (shell/dev).
    LazyLoader {
        active: Quickshell.env("ISLA_DEV") === "1"

        DevHooks {}
    }

    // Each output's wallpaper, only while Isla draws it
    // (modules.isla.wallpaper.enable).
    LazyLoader {
        active: Wallpaper.enabled

        Variants {
            model: Quickshell.screens

            delegate: WallpaperLayer {}
        }
    }

    Variants {
        id: islands

        model: Quickshell.screens

        delegate: IslaWindow {}
    }

    // The scrim behind a card or overlay outside the island's own surface
    // (the pairing card, the session countdown, the window switcher), one
    // per monitor, mapped only while one holds it there.
    Variants {
        model: Quickshell.screens

        delegate: Scrim {}
    }

    // Keep awake (services/power/KeepAwake): an idle inhibitor on the
    // first island's window, which stays mapped, so it outlives the
    // Control center; Hyprland and hypridle honour it.
    IdleInhibitor {
        window: islands.instances.length > 0 ? islands.instances[0] : null
        enabled: KeepAwake.on
    }

    // With Isla's lock on (modules.isla.lock, ISLA_LOCKER): what the lock
    // screen (shell/lock.qml, its own process) may show, the count of
    // notifications waiting and the weather line, and its backdrops,
    // baked ahead of any lock. Nothing of it while another locker locks.
    LazyLoader {
        active: Session.islaLocker !== ""

        Scope {
            LockFactsFile {}
            LockBakes {}
        }
    }

    // The window switcher (Alt+Tab), drawn on the focused monitor.
    Variants {
        model: Quickshell.screens

        delegate: SwitcherWindow {}
    }

    SwitcherIpc {}

    // The workspace overview (Super+grave), drawn on the focused monitor.
    Variants {
        model: Quickshell.screens

        delegate: OverviewWindow {}
    }

    OverviewIpc {}

    // The Features map (Super+/), drawn on the focused monitor; unmapped
    // and empty while closed.
    Variants {
        model: Quickshell.screens

        delegate: GuideWindow {}
    }

    GuideIpc {}

    // The polkit dialog (modules.isla.polkit.enable), centred on the
    // focused monitor over every monitor's scrim.
    LazyLoader {
        active: Polkit.enabled

        Variants {
            model: Quickshell.screens

            delegate: PolkitWindow {}
        }
    }

    PolkitIpc {}

    IslaIpc {
        windows: islands
    }

    // The power mode's own IPC target, `isla-power`.
    PowerIpc {}

    // `isla-night` and `isla-display`.
    DisplayIpc {}

    // `isla-system`: Super+M's System card.
    SystemIpc {}

    // Light and dark, the palette and the Settings app's Appearance.
    ThemeIpc {}

    // The Wallpaper page and the wallpaper of each output.
    WallpaperIpc {}

    // `isla-notifications`: Super+Shift+N clears the ones on screen.
    NotificationsIpc {}

    // `isla-settings`: the Settings app (Super+Shift+comma).
    SettingsIpc {}

    // `isla-picker` and `isla-ocr`: the color picker and text from a region.
    ToolsIpc {}

    // `isla-annotate`: Super+Shift+D, the screenshot's Edit.
    AnnotateIpc {}

    // `isla-capture`: Print's bar and the direct shots.
    CaptureIpc {}

    // `isla-viewer`: Isla Viewer, for isla-open viewer and the pictures'
    // and videos' desktop entry.
    ViewerIpc {}

    // `isla-ytmusic`: YouTube Music (Super+Y).
    YouTubeMusicIpc {}

    // The Wallhaven page, with words to search.
    WallhavenIpc {}

    // The Steam Workshop page, with words to search.
    WorkshopIpc {}

    // `isla-recorder`: the screen recorder.
    RecorderIpc {}

    // The corners around a region being recorded.
    RecordMarks {}

    // `isla-notes`: the Scratchpad card.
    NotesIpc {}
}
