// Dev IPC (target isladevbubble): detach, open, close and merge bubbles, and hang a fake ear, for scene scripts.
import QtQuick
import Quickshell.Io
import qs.services.desktop
import qs.services.island

// Every function takes the monitor's output name and returns "ok" or why
// not:
//   detach(screen, key)      the glance `key` buds from the pill's side
//                            edge into a bubble (as Super+Alt+B)
//   open(screen, key)        grows the bubble `key` into its card
//   close(screen)            closes the open bubble card
//   merge(screen, key)       sinks the bubble `key` back into the pill
//   ear(screen, app, title)  an ear from `app` ("whatsapp", "slack" or
//                            anything: a bell) saying `title`; holds 4 s
//   ring(screen, title)      a ringing call's ear, kept until dropEar
//   dropEar(screen, key)     sends the ear `key` back ("ring" for ring)
//   pull(screen, key, dy)    poses the pull bud of `key` at `dy` px (a
//                            frozen pull frame); dy < 0 lets it go
IpcHandler {
    target: "isladevbubble"

    function deckOf(screen: string): var {
        return Decks.deck(screen);
    }

    function detach(screen: string, key: string): string {
        const d = deckOf(screen);
        if (!d)
            return "no deck";
        return d.bubbles.detach(key, "key") ? "ok" : d.bubbles.reason(key);
    }

    function open(screen: string, key: string): string {
        const d = deckOf(screen);
        if (!d || !d.bubbles.has(key))
            return "no bubble";
        d.bubbles.openCard(key);
        return d.bubbles.cardKey === key ? "ok" : "refused";
    }

    function close(screen: string): string {
        const d = deckOf(screen);
        if (!d)
            return "no deck";
        d.bubbles.closeCard();
        return "ok";
    }

    function merge(screen: string, key: string): string {
        const d = deckOf(screen);
        if (!d || !d.bubbles.has(key))
            return "no bubble";
        d.bubbles.merge(key);
        return "ok";
    }

    function ear(screen: string, app: string, title: string): string {
        const d = deckOf(screen);
        if (!d)
            return "no deck";
        const icon = AppIcons.lookup([app]);
        d.bubbles.ear({
            key: "dev:" + Date.now(),
            icon: icon,
            title: title,
            ring: false,
            open: () => d.say(title + ", aberto")
        });
        return "ok";
    }

    function ring(screen: string, title: string): string {
        const d = deckOf(screen);
        if (!d)
            return "no deck";
        d.bubbles.ear({
            key: "ring",
            icon: "",
            title: title,
            ring: true,
            open: () => d.bubbles.dropEar("ring")
        });
        return "ok";
    }

    function dropEar(screen: string, key: string): string {
        const d = deckOf(screen);
        if (!d)
            return "no deck";
        d.bubbles.dropEar(key);
        return "ok";
    }

    function pull(screen: string, key: string, dy: int): string {
        const d = deckOf(screen);
        if (!d)
            return "no deck";
        const b = d.bubbles;
        if (dy < 0)
            return b.pullEnd(false) ? "detached" : "retracted";
        if (b.pullKey === "" && !b.canBubble(key))
            return b.reason(key);
        b.pullKey = key;
        b.pullDx = 0;
        b.pullDy = dy;
        return "ok";
    }

    function morph(screen: string, key: string, pct: int): string {
        const d = deckOf(screen);
        const it = d && d.bubbles.layer ? d.bubbles.layer.bubbles[key] : null;
        if (!it)
            return "no bubble";
        d.bubbles.openCard(key);
        if (d.bubbles.cardKey !== key)
            return "refused";
        // Smoothstep of the way, like the mock's frozen morph.
        const k = Math.max(0, Math.min(100, pct)) / 100;
        const e = k * k * (3 - 2 * k);
        for (const [sp, from] of [[it.bw, it.miniW], [it.bh, 32], [it.br, 16]]) {
            sp.snap();
            sp.value = from + (sp.target - from) * e;
        }
        return "ok";
    }

    function earPose(screen: string, pose: string): string {
        const d = deckOf(screen);
        const items = d && d.bubbles.layer ? d.bubbles.layer.earItems : [];
        if (items.length === 0)
            return "no ear";
        items[items.length - 1].freeze(pose);
        return "ok";
    }
}
