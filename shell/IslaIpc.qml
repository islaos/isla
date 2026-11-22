// The `isla` IPC handler: every command the binds, isla-open, isla-demo and isla-share-picker send to the island.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.calendar.live
import qs.apps.discord
import qs.apps.files
import qs.apps.slack
import qs.apps.spotify
import qs.apps.telegram
import qs.apps.whatsapp
import qs.services.demo
import qs.services.island
import qs.services.launcher
import qs.services.state
import qs.services.system
import qs.share

// `qs -p <dir> ipc call isla toggleLauncher`. Quickshell takes one handler
// per target, so the island's commands all live here; shell.qml creates
// it with the islands it reaches for Keep open. The islands sit on a
// Scope around the handler: Quickshell exposes every property of an
// IpcHandler over IPC, and a list of windows cannot cross it.
Scope {
    id: ipc

    // The per-monitor islands (shell.qml's Variants of IslaWindow).
    required property var windows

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

        // Super: one tap toggles the launcher, a second within a moment
        // turns it into the panel (SuperTap).
        function superTap(): void {
            SuperTap.tap();
        }

        // Super+V: the launcher in clipboard mode on the focused monitor,
        // closed when it already shows it; a launcher open in another mode
        // switches to it.
        function toggleClipboard(): void {
            if (!IslaState.launcherOpen)
                IslaState.openLauncher("", "clip");
            else if (IslaState.launcherMode === "clip")
                IslaState.closeLauncher();
            else
                IslaState.launcherMode = "clip";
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
            Decks.toggleHome();
        }

        // Super+C: the Control center on the focused monitor, or closed
        // where it is open. openControl opens it at a page ("sound"; one
        // it does not have yet opens its front).
        function toggleControl(): void {
            ControlCenter.toggle(Decks.focused());
        }

        function openControl(page: string): void {
            ControlCenter.open(Decks.focused(), page);
        }

        // The volume keys (XF86AudioRaiseVolume, LowerVolume, Mute):
        // `action` is up, down or mute, on the default output, with its
        // OSD. Prints the volume ("62%", "Muted") or the usage.
        function volume(action: string): string {
            return SystemStatus.volumeKey(action);
        }

        // The microphone keys (XF86AudioMicMute): `action` is mute, up or
        // down, on the default input, with its OSD.
        function mic(action: string): string {
            return SystemStatus.micKey(action);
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
            Decks.closeOpen();
        }

        // Super+Alt+Up: dismisses a temporary glance, else closes.
        function glanceDismiss(): void {
            Decks.dismiss();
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
            Decks.detach();
        }

        // Shift+F10 / Menu: the quick actions of the glance on screen.
        function glanceMenu(): void {
            Decks.menu();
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
            IslaState.toggleWebApp("whatsapp");
        }

        function openWhatsApp(): void {
            IslaState.openWebApp("whatsapp");
        }

        function closeWhatsApp(): void {
            IslaState.closeWebApp("whatsapp");
        }

        // Opens a WhatsApp link (whatsapp://send?phone=, wa.me, a group
        // invite) in the WhatsApp view: the chat with any text in the
        // composer, never sent. Prints "opened" or "unsupported".
        function openWhatsAppUrl(url: string): string {
            return WhatsApp.openUrl(url) ? "opened" : "unsupported";
        }

        // Stops the background WhatsApp page until the next open.
        function quitWhatsApp(): void {
            IslaState.quitWebApp("whatsapp");
        }

        // Slack (the web client) on the focused monitor. Bound to Super+A.
        // Loaded on first open and kept running afterwards, like WhatsApp.
        function toggleSlack(): void {
            IslaState.toggleWebApp("slack");
        }

        function openSlack(): void {
            IslaState.openWebApp("slack");
        }

        // Opens a Slack link (slack://channel?team=&id=, a workspace's
        // archives link, app.slack.com/client) in the Slack view. Prints
        // "opened" or "unsupported".
        function openSlackUrl(url: string): string {
            return Slack.openUrl(url) ? "opened" : "unsupported";
        }

        function closeSlack(): void {
            IslaState.closeWebApp("slack");
        }

        // Stops the background Slack page until the next open.
        function quitSlack(): void {
            IslaState.quitWebApp("slack");
        }

        // Discord (its web app) on the focused monitor. Bound to Super+G.
        // Loaded on first open and kept running afterwards, like WhatsApp.
        function toggleDiscord(): void {
            IslaState.toggleWebApp("discord");
        }

        function openDiscord(): void {
            IslaState.openWebApp("discord");
        }

        function closeDiscord(): void {
            IslaState.closeWebApp("discord");
        }

        // Opens a Discord link (discord://, a channel, an invite) in the
        // Discord view. Prints "opened" or "unsupported".
        function openDiscordUrl(url: string): string {
            return Discord.openUrl(url) ? "opened" : "unsupported";
        }

        // Stops the background Discord page until the next open.
        function quitDiscord(): void {
            IslaState.quitWebApp("discord");
        }

        // Telegram (Telegram Web A) on the focused monitor. Bound to
        // Super+T. Loaded on first open and kept running afterwards.
        function toggleTelegram(): void {
            IslaState.toggleWebApp("telegram");
        }

        function openTelegram(): void {
            IslaState.openWebApp("telegram");
        }

        function closeTelegram(): void {
            IslaState.closeWebApp("telegram");
        }

        // Opens a Telegram link (tg://, t.me) in the Telegram view. Prints
        // "opened" or "unsupported".
        function openTelegramUrl(url: string): string {
            return Telegram.openUrl(url) ? "opened" : "unsupported";
        }

        // Stops the background Telegram page until the next open.
        function quitTelegram(): void {
            IslaState.quitWebApp("telegram");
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

        // Super+Shift+C.
        function toggleCalendar(): void {
            IslaState.toggleCalendar("");
        }

        // Mail on `screen` ("" = the focused monitor) with an optional
        // request, JSON {"account", "box", "category", "query", "thread"}
        // or "".
        function openMail(screen: string, request: string): void {
            IslaState.openMail(screen, request ? JSON.parse(request) : null);
        }

        function closeMail(): void {
            IslaState.closeMail();
        }

        // Super+Shift+M.
        function toggleMail(): void {
            IslaState.toggleMail("");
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
            const w = d ? ipc.windows.instances.find(i => i.screenName === d.screenName) : null;
            return w && w.toggleKeepOpen() ? (w.keptOpen ? "on" : "off") : "no app";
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
        // whatsapp, discord, telegram, calendar or generic. It shows even in Do Not
        // Disturb and demo mode; its Reply never sends anything.
        function demoNotify(kind: string): string {
            return DemoNotices.send(kind) ? "sent" : "kind is slack, whatsapp, discord, telegram, calendar or generic";
        }
    }
}
