// Dev IPC (target isladev): a monitor's deck state as JSON, for scene scripts and frame traces.
import QtQuick
import Quickshell.Io
import qs.services.island

// `qs ipc call isladev deckState DP-2` prints one flat object: the pager,
// Início's layer, the open view, the pill's shape, and what each area adds
// through `extra` (bubbles, ears, temps, menu, edit).
IpcHandler {
    target: "isladev"

    function deckState(screen: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "{}";
        const s = d.shape;
        return JSON.stringify({
            screen: d.screenName,
            t: Date.now(),
            pos: d.pos.value,
            index: d.index,
            key: d.currentKey,
            keys: d.entries.map(e => e.key),
            awake: d.awake.value,
            upper: d.upper,
            jumping: d.jumping,
            openView: d.openView,
            openKey: d.openKey,
            w: s ? s.bodyWidth : 0,
            h: s ? s.bodyHeight : 0,
            r: s ? s.radius : 0,
            bubbles: d.bubbles.trace(),
            temps: d.temps.list.map(t => t.key),
            menu: d.menu.key,
            edit: d.edit.on,
            said: d.announcement
        });
    }
}
