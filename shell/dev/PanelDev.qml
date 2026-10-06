// Dev IPC (target isladevpanel): opens the panel, the notifications screen or the island settings on a monitor's deck; fakes their data.
import QtQuick
import Quickshell.Io
import qs.apps.spotify
import qs.notifications
import qs.services.island

// `qs ipc call isladevpanel open DP-2 notifications` opens that view as a
// click would ("panel", "notifications" or "settings"); opening
// "notifications" while the panel is open gives it the back chevron, as
// the panel's expand button does. `close DP-2` closes the open view.
// Both return "ok", or "no deck" / "bad view". `clearHistory` dismisses
// every notification (the history and Pendentes empty), returns "ok":
// scenes that fill the history with notify-send start from it.
// `pend(summary)` puts the newest history notification with that summary
// in Pendentes too, returns the Pendentes count or "none".
// `lyrics(mode)` sets the Spotify mock's lyrics source ("ok", "offline",
// "hang"; isladevmedia play turns the mock on): "offline" leaves the
// media card without its lyric line, as the mock's panel draws it. Scenes
// that use it set "ok" back after their shot. Returns "ok" or "no mock".
IpcHandler {
    target: "isladevpanel"

    function open(screen: string, view: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        if (!["panel", "notifications", "settings"].includes(view))
            return "bad view";
        d.openScreen(view);
        return "ok";
    }

    function close(screen: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        d.close("ipc");
        return "ok";
    }

    function clearHistory(): string {
        NotificationCenter.clearHistory();
        return "ok";
    }

    function pend(summary: string): string {
        const n = NotificationCenter.history.find(h => h.summary === summary);
        if (!n)
            return "none";
        Pending.add(n);
        return String(Pending.count);
    }

    function lyrics(mode: string): string {
        if (!Spotify.mock)
            return "no mock";
        Spotify.setMockLyrics(mode);
        return "ok";
    }
}
