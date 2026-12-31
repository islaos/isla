// The `isla` IPC target, part 2: Spotify, the web apps and Files, added to the shell's commands.
import Quickshell.Io
import qs.services.launcher
import qs.services.system
import qs.apps.discord
import qs.apps.files
import qs.apps.slack
import qs.apps.spotify
import qs.apps.telegram
import qs.apps.whatsapp
import qs.services.island
import qs.services.state

IpcShell {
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
        const result = IslaState.spotifyEnabled ? Spotify.openUri(uri) : "unsupported";
        if (result !== "unsupported")
            IslaState.openSpotify();
        return result;
    }

    // Media keys (XF86AudioPlay, Pause, Next, Prev in hyprland.lua):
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
        return IslaState.appsEnabled.whatsapp && WhatsApp.openUrl(url) ? "opened" : "unsupported"; // i18n: not text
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
        return IslaState.appsEnabled.slack && Slack.openUrl(url) ? "opened" : "unsupported"; // i18n: not text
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
        return IslaState.appsEnabled.discord && Discord.openUrl(url) ? "opened" : "unsupported"; // i18n: not text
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
        return IslaState.appsEnabled.telegram && Telegram.openUrl(url) ? "opened" : "unsupported"; // i18n: not text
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
}
