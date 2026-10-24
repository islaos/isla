//@ pragma UseQApplication
// Isla's entrypoint: the per-monitor islands, the Files and calendar starts and the `isla` IPC handler (IslaIpc).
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
// island logs its rate at start (pill/FrameRateCheck).
//@ pragma Env QSG_RENDER_LOOP = threaded
// With more than one window exposed (an island per monitor), the threaded
// loop's default animation driver stops ticking on vsync and falls back to
// one timer at the primary screen's refresh rate, read once at startup: 60
// fps for good if the shell starts before the monitors reach their mode,
// judder on every other monitor. The simple driver advances on wall time
// in each window's own frame. Its cost: while anything animates, an island
// that drew a frame in the meantime keeps drawing at its rate until the
// animation ends.
//@ pragma Env QSG_USE_SIMPLE_ANIMATION_DRIVER = 1
// App icons come from the Isla icon theme (../isla-icons, installed by Home
// Manager), whatever theme the platform plugin would report.
//@ pragma IconTheme Isla

import QtQuick
import Quickshell
import qs.apps.calendar
import qs.apps.calendar.live
import qs.apps.calendar.notify
import qs.apps.files
import qs.dev
import qs.pairing
import qs.pill
import qs.services.bluetooth

// Island shell: a Dynamic Island style pill at the top of every monitor that
// is both the status bar and the app launcher.
ShellRoot {
    // The Files core runs all session: it answers the file manager and
    // file chooser D-Bus names even while no Files view is open. So does
    // the calendar: its helper, the live meeting and its banners. And the
    // Bluetooth pairing agent (isla-system), registered before any pairing.
    Component.onCompleted: {
        Files.start();
        CalendarStore.start();
        LiveCalendar.start();
        CalendarNotices.start();
        Pairing.start();
    }

    // Dev only: test hooks for the sandbox (shell/dev).
    LazyLoader {
        active: Quickshell.env("ISLA_DEV") === "1"

        DevHooks {}
    }

    Variants {
        id: islands

        model: Quickshell.screens

        delegate: IslaWindow {}
    }

    // The scrim behind the pairing card, one per monitor, mapped only
    // while the card shows there.
    Variants {
        model: Quickshell.screens

        delegate: PairingScrim {}
    }

    IslaIpc {
        windows: islands
    }
}
