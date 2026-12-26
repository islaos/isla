// Dev IPC (target isladevpanel): opens the panel, the notifications screen or the Control center on a monitor's deck, reports the hub, fakes their data.
import QtQuick
import Quickshell.Io
import qs.apps.spotify
import qs.notifications
import qs.services.island

// `qs ipc call isladevpanel open DP-2 notifications` opens that view as a
// click would ("panel" or "notifications"); opening
// "notifications" while the panel is open gives it the back chevron, as
// the panel's expand button does. `close DP-2` closes the open view.
// Both return "ok", or "no deck" / "bad view". `clearHistory` dismisses
// every notification (the history and Pendentes empty), returns "ok":
// scenes that fill the history with notify-send start from it.
// `clearUndoable` is the Clear all button (held for the Undo window),
// `undoClear` its Undo; both return "ok".
// `pend(summary)` puts the newest history notification with that summary
// in Pendentes too, returns the Pendentes count or "none".
// `lyrics(mode)` sets the Spotify mock's lyrics source ("ok", "offline",
// "hang"; isladevmedia play turns the mock on). Scenes that use it set
// "ok" back after their shot. Returns "ok" or "no mock".
// `hub(screen)` reports the panel's hub as JSON: open, height, the
// keyboard sections ("name:count") and focus ("name:index", "" before a
// key), the live strip's keys, the widgets drawn, apps per row, the
// notification rows and the history's length. `tile(screen, name)` opens a glance as
// a click on its tile does, `chip(screen, key)` a live strip entry (a
// carousel key: "call", "notif:1", "timer") as a click on its chip
// ("ok", "no deck", "no glance", "no chip"). `control(screen, page)`
// opens the Control center at `page` as the panel's status buttons do
// (from the panel when it is open), "ok" or "no deck".
IpcHandler {
    target: "isladevpanel"

    function open(screen: string, view: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        if (!["panel", "notifications"].includes(view))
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

    function control(screen: string, page: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        if (d.openView === "panel")
            d.hub.run(() => ControlCenter.open(d, page));
        else
            ControlCenter.open(d, page);
        return "ok";
    }

    function hub(screen: string): string {
        const d = Decks.deck(screen);
        return d && d.panel ? JSON.stringify(d.panel.hubState()) : "no deck";
    }

    function tile(screen: string, name: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        if (!d.defOf({
            id: name
        }))
            return "no glance";
        d.hub.open({
            key: name,
            id: name,
            kind: "glance",
            data: null
        });
        return "ok";
    }

    function chip(screen: string, key: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        const e = d.entries.find(x => x.key === key && (x.kind === "live" || x.kind === "temp"));
        if (!e)
            return "no chip";
        d.hub.open(e);
        return "ok";
    }

    function clearHistory(): string {
        NotificationCenter.clearHistory();
        return "ok";
    }

    function clearUndoable(): string {
        NotificationCenter.clearHistory(true);
        return "ok";
    }

    function undoClear(): string {
        NotificationCenter.clearing.undo();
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
