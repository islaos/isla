//@ pragma UseQApplication
// Isla's entrypoint: the per-monitor islands, the Files and calendar starts and the `isla` IPC handler.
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
import Quickshell.Io
import qs.apps.calendar
import qs.apps.calendar.live
import qs.apps.calendar.notify
import qs.apps.files
import qs.apps.slack
import qs.apps.spotify
import qs.apps.whatsapp
import qs.dev
import qs.pill
import qs.services.demo
import qs.services.island
import qs.services.state
import qs.services.system
import qs.share

// Island shell: a Dynamic Island style pill at the top of every monitor that
// is both the status bar and the app launcher.
ShellRoot {
    // The Files core runs all session: it answers the file manager and
    // file chooser D-Bus names even while no Files view is open. So does
    // the calendar: its helper, the live meeting and its banners.
    Component.onCompleted: {
        Files.start();
        CalendarStore.start();
        LiveCalendar.start();
        CalendarNotices.start();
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

    // `qs -p <dir> ipc call isla toggleLauncher`
    IpcHandler {
        target: "isla"

        function toggleLauncher(): void {
            IslaState.toggleLauncher();
        }

        function openLauncher(): void {
            IslaState.openLauncher();
        }

        function closeLauncher(): void {
            IslaState.closeLauncher();
        }

        // Floating over windows (default) or reserving the pill's strip.
        // Persisted across restarts.
        function toggleReserve(): void {
            IslaState.toggleReserve();
        }

        // Do Not Disturb: notifications go to the history without a banner;
        // critical ones still show. Persisted across restarts.
        function toggleDnd(): void {
            IslaState.toggleDnd();
        }

        // Pins the expanded Home as the rest form on every monitor, or the
        // minimal pill again (Home's Pin expanded pill). Persisted.
        function togglePinned(): void {
            IslaState.togglePinned();
            const d = Decks.focused();
            if (d)
                d.home.pinHere();
        }

        // Super+I: the panel on the focused monitor, as a click on Home
        // opens it (an app view or the launcher there closes first), or
        // closed when it is already open there.
        function toggleHome(): void {
            const d = Decks.focused();
            if (!d)
                return;
            if (d.openView === "panel") {
                d.close("key");
                return;
            }
            if (d.appOpen)
                IslaState.closeApps("");
            d.openScreen("panel");
        }

        // Super+Alt+= / Super+Alt+- / Super+Alt+0: the interface size, a
        // step up ("in"), down ("out") or back to 100% ("reset"). Persisted.
        function uiScale(step: string): void {
            IslaState.stepUiScale(step);
        }

        // The appearance: "auto" (the system's mode), "light" or "dark".
        // Persisted, like the Island settings row.
        function appearance(mode: string): string {
            if (["auto", "light", "dark"].indexOf(mode) < 0)
                return "appearance is auto, light or dark";
            IslaState.setIslandPref("appearance", mode);
            return "ok";
        }

        // The glance carousel of the focused monitor (gestures SPEC 7):
        // Super+Alt+[ and Super+Alt+].
        function glanceNext(): void {
            Decks.focused()?.step(1);
        }

        function glancePrev(): void {
            Decks.focused()?.step(-1);
        }

        // Super+Alt+Down: opens the glance on screen (Home: the panel),
        // or the focused bubble's card.
        function glanceOpen(): void {
            Decks.focused()?.activate("key");
        }

        // Closes the open view or bubble card: back to the same glance.
        function glanceClose(): void {
            const d = Decks.focused();
            if (!d)
                return;
            if (d.bubbles.cardKey !== "")
                d.bubbles.closeCard();
            else
                d.close("key");
        }

        // Super+Alt+Up: dismisses a temporary glance, else closes.
        function glanceDismiss(): void {
            const d = Decks.focused();
            if (d && d.current && d.current.kind === "temp")
                d.temps.dismiss(d.currentKey);
            else
                glanceClose();
        }

        // Super+Alt+Home: Home, crossfading.
        function glanceHome(): void {
            Decks.focused()?.jumpTo("home");
        }

        // Super+Alt+1..9: glance `n` (1 based), crossfading.
        function glanceJump(n: int): void {
            Decks.focused()?.jump(n - 1);
        }

        // Super+Alt+B: the glance on screen into a bubble.
        function glanceDetach(): void {
            const d = Decks.focused();
            if (d)
                d.bubbles.detach(d.currentKey);
        }

        // Shift+F10 / Menu: the quick actions of the glance on screen.
        function glanceMenu(): void {
            const d = Decks.focused();
            if (d)
                d.menu.show(d.currentKey, "pill");
        }

        // The Spotify app view on the focused monitor.
        function toggleSpotify(): void {
            IslaState.toggleSpotify();
        }

        function openSpotify(): void {
            IslaState.openSpotify();
        }

        function closeSpotify(): void {
            IslaState.closeSpotify();
        }

        // Plays a Spotify link (spotify:track:<id>, an album, playlist,
        // artist, episode or show, or its open.spotify.com page) and shows
        // Spotify. Prints "playing", "signed-out" (shown, nothing played) or
        // "unsupported" (nothing done). isla-open is the handler that calls
        // it.
        function openSpotifyUri(uri: string): string {
            const result = Spotify.openUri(uri);
            if (result !== "unsupported")
                IslaState.openSpotify();
            return result;
        }

        // Media keys (XF86AudioPlay, Pause, Next, Prev in hyprland.conf):
        // `action` is playPause, play, pause, next or previous. Spotify
        // Connect plays them when Spotify is the player or no other app
        // plays, so they reach Spotify on a phone too; else the MPRIS
        // player. Prints "spotify", "mpris", "none" (nothing to drive) or
        // "unsupported".
        function spotify(action: string): string {
            return Media.mediaKey(action);
        }

        // WhatsApp Web on the focused monitor. Loaded on first open and
        // kept alive afterwards, so chats stay loaded between toggles.
        function toggleWhatsApp(): void {
            IslaState.toggleWhatsApp();
        }

        function openWhatsApp(): void {
            IslaState.openWhatsApp();
        }

        function closeWhatsApp(): void {
            IslaState.closeWhatsApp();
        }

        // Opens a WhatsApp link (whatsapp://send?phone=, wa.me, a group
        // invite) in the WhatsApp view: the chat with any text in the
        // composer, never sent. Prints "opened" or "unsupported".
        function openWhatsAppUrl(url: string): string {
            return WhatsApp.openUrl(url) ? "opened" : "unsupported";
        }

        // Stops the background WhatsApp page until the next open.
        function quitWhatsApp(): void {
            IslaState.quitWhatsApp();
        }

        // Slack (the web client) on the focused monitor. Bound to Super+A.
        // Loaded on first open and kept running afterwards, like WhatsApp.
        function toggleSlack(): void {
            IslaState.toggleSlack();
        }

        function openSlack(): void {
            IslaState.openSlack();
        }

        // Opens a Slack link (slack://channel?team=&id=, a workspace's
        // archives link, app.slack.com/client) in the Slack view. Prints
        // "opened" or "unsupported".
        function openSlackUrl(url: string): string {
            return Slack.openUrl(url) ? "opened" : "unsupported";
        }

        function closeSlack(): void {
            IslaState.closeSlack();
        }

        // Stops the background Slack page until the next open.
        function quitSlack(): void {
            IslaState.quitSlack();
        }

        // Isla Files (the file manager) on the focused monitor. Bound to
        // Super+E.
        function toggleFiles(): void {
            IslaState.toggleFiles();
        }

        function openFiles(): void {
            IslaState.openFiles();
        }

        // Files at `path` on the focused monitor: a folder opens there, a
        // file opens its folder with it selected. (Quickshell IPC has no
        // optional arguments, hence a second function.)
        function openFilesAt(path: string): void {
            Files.openAt(path);
        }

        // Just starts the Files core (its D-Bus activation helper).
        function startFiles(): void {
            Files.start();
        }

        function closeFiles(): void {
            IslaState.closeFiles();
        }

        // The calendar app on `screen` ("" = the focused monitor) with an
        // optional request, JSON {"day": "2026-10-06", "mode": "week",
        // "eventId", "compose": "quick"|"form", "search"} or "".
        function openCalendar(screen: string, request: string): void {
            const r = request ? JSON.parse(request) : null;
            if (r && typeof r.day === "string") {
                const [y, m, d] = r.day.split("T")[0].split("-").map(Number);
                r.day = r.day ? new Date(y, m - 1, d) : null;
            }
            IslaState.openCalendar(screen, r);
        }

        function closeCalendar(): void {
            IslaState.closeCalendar();
        }

        // Super+Alt+C.
        function toggleCalendar(): void {
            IslaState.toggleCalendar("");
        }

        // Super+Alt+J: joins the live meeting (or the switch target in a
        // call, or the next meeting within 10 min) in the browser.
        function joinMeeting(): void {
            LiveCalendar.joinNow();
        }

        // Keep open (pill/KeepOpen) for the app on the focused monitor's
        // island: kept open, a click outside no longer closes it. Prints
        // "on", "off" or "no app" (nothing there can be kept open).
        function toggleKeepOpen(): string {
            const d = Decks.focused();
            const w = d ? islands.instances.find(i => i.modelData.name === d.screenName) : null;
            if (!w || !w.toggleKeepOpen())
                return "no app";
            return w.keptOpen ? "on" : "off";
        }

        // The screen share picker on the focused monitor, for
        // isla-share-picker (modules/share-picker.sh): `fifo` gets one line
        // back, "screen:<output>", "window:<handle>", "region" or ""
        // (cancel); `windows` is the portal's XDPH_WINDOW_SHARING_LIST.
        // Prints "shown".
        function pickShare(fifo: string, windows: string): string {
            SharePicker.open(fifo, windows);
            return "shown";
        }

        // Closes the picker if it still shows the request answering to
        // `fifo` (the script gave up waiting).
        function cancelShare(fifo: string): void {
            SharePicker.drop(fifo);
        }

        // Demo mode (Super+Alt+P, services/demo/Demo.qml): `action` is on,
        // off, toggle or status. Never saved: every start is off. Prints
        // "on" or "off" after the change.
        function demo(action: string): string {
            if (action === "toggle")
                Demo.toggle();
            else if (action === "on" || action === "off")
                Demo.set(action === "on");
            else if (action !== "status")
                return "demo is on, off, toggle or status";
            return Demo.active ? "on" : "off";
        }

        // A fake notification for a demo recording: `kind` is slack,
        // whatsapp, calendar or generic. It shows even in Do Not Disturb
        // and demo mode; its Reply never sends anything.
        function demoNotify(kind: string): string {
            return DemoNotices.send(kind) ? "sent" : "kind is slack, whatsapp, calendar or generic";
        }
    }
}
