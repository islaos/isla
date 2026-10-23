// Dev IPC (target isladevinput): opens the quick actions card, drives edit mode and scrubs the wheel on a monitor's island, for scene scripts.
import QtQuick
import Quickshell.Io
import qs.services.island

// Every function takes the monitor name and answers "ok" or "no deck".
// - menu(screen, key): the quick actions of entry `key` ("" = the glance
//   on screen) under the pill, first row focused as by Shift+F10.
// - menuHide(screen): closes the card.
// - edit(screen): enters edit mode (as a 450 ms long press).
// - editMove(screen, name, to): moves the chip `name` to slot `to`.
// - editToggle(screen, name): the chip's eye (Show in pill / Home only);
//   returns the working pill set.
// - editDone(screen): Pronto (applies and leaves).
// - wheel(screen, px): a touchpad's pixel stream, space separated deltas
//   (positive pages forward) fed to the pill's wheel at once; it settles
//   150 ms after, as after a real stream. The sandbox only sends notches.
IpcHandler {
    target: "isladevinput"

    function menu(screen: string, key: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        d.resolve();
        d.menu.show(key || d.currentKey, "pill", "key");
        return d.menu.open ? "ok" : "refused";
    }

    function menuHide(screen: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        d.menu.hide();
        return "ok";
    }

    function edit(screen: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        d.edit.enter();
        return "ok";
    }

    function editMove(screen: string, name: string, to: int): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        d.edit.move(name, to);
        return d.edit.order.join(",");
    }

    function editToggle(screen: string, name: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        d.edit.toggle(name);
        return d.edit.pill.join(",");
    }

    function editDone(screen: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        d.edit.exit(true);
        return "ok";
    }

    function wheel(screen: string, px: string): string {
        const d = Decks.deck(screen);
        if (!d || !d.wheel)
            return "no deck";
        for (const p of px.split(/\s+/).filter(s => s !== ""))
            d.wheel.scrub(Number(p));
        return "ok";
    }
}
