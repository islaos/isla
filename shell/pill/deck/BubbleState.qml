// The deck's bubbles: up to two glances detached beside the pill, the card one has open, and the ears.
import QtQuick
import qs.services.island

// SPEC 2.3 and 2.5. `list` holds { key, id, side, from } (right first,
// then left; `from` "pull" or "edge", where it buds from); a bubbled glance
// leaves the carousel (`names`). `cardKey` is the bubble grown into its
// card, "" when none. `ears` holds the arrival cues hanging beside the
// island while it is busy. BubbleLayer (shell/pill/bubbles) registers as
// `layer` and draws them; this object only holds the state.
//
// The pill's drag down (GlancePager input) writes `pullKey`, `pullDx` and
// `pullDy` while it pulls and calls pullEnd() on release.
QtObject {
    id: state

    required property var deck

    // The pointer is over a bubble or an ear.
    property bool hovered: false
    // The pairing card is over the island (pairing/): the bubbles tuck
    // away and none grows into its card.
    property bool covered: false

    property var list: []
    property string cardKey: ""
    property var ears: []
    readonly property var names: list.map(b => b.id)

    // The glance being pulled down out of the pill, and the pull.
    property string pullKey: ""
    property real pullDx: 0
    property real pullDy: 0

    // The drawing (BubbleLayer): rects for rectOf() and trace().
    property var layer: null

    readonly property int max: 2
    readonly property int pinAt: 36

    // An ear went back behind the island: it swells 2 to 3 px.
    signal swallowed

    // A 260 ms crossfade on this monitor only (never mirrored by sync).
    function jumpHere(key) {
        if ("localMove" in deck)
            deck.localMove = true;
        deck.jumpTo(key, 260);
    }

    function has(key) {
        return list.some(b => b.key === key);
    }

    function find(key) {
        return list.find(b => b.key === key) ?? null;
    }

    function labelOf(key) {
        const b = find(key);
        return deck.labelOf(b ?? deck.entryAt(deck.indexOf(key)));
    }

    // Why `key` cannot become a bubble, "" when it can.
    function reason(key) {
        const e = deck.entryAt(deck.indexOf(key));
        const d = deck.defOf(e);
        if (!e || !d || !d.bubbleable || (e.kind !== "glance" && e.kind !== "live"))
            return (d ? d.label : key) + " can't become a bubble";
        if (has(key))
            return "already in a bubble";
        if (list.length >= max)
            return "already 2 bubbles, return one first";
        return "";
    }

    function canBubble(key) {
        return reason(key) === "";
    }

    // Announces why `key` was refused (the pill's own stretch is the motion).
    function refuse(key) {
        deck.say(reason(key));
    }

    // Detaches the entry `key` into a bubble, budding from the pill's side
    // edge (`how` "pull": from the pulled bud); false when refused.
    function detach(key, how) {
        const why = reason(key);
        if (why !== "") {
            deck.say(why);
            return false;
        }
        const e = deck.entryAt(deck.indexOf(key));
        const side = list.some(b => b.side === "r") ? "l" : "r";
        const wasCurrent = deck.currentKey === key;
        deck.menu.hide();
        if (wasCurrent)
            deck.carousel.keepNext = "home";
        list = list.concat([
            {
                key: key,
                id: e.id,
                kind: e.kind,
                data: e.data,
                side: side,
                from: how === "pull" ? "pull" : "edge"
            }
        ]);
        deck.say(deck.labelOf(e) + " popped out as a bubble " + (side === "r" ? "on the right" : "on the left"));
        return true;
    }

    // The pull was let go: past 36 px it detaches, else the bud retracts.
    function pullEnd(cancelled) {
        const key = pullKey;
        const ok = key !== "" && !cancelled && pullDy >= pinAt && detach(key, "pull");
        pullKey = "";
        pullDx = 0;
        pullDy = 0;
        return ok;
    }

    // Puts the bubble `key` back in the carousel at its place; the pager
    // crossfades to it while the bubble sinks into the pill. A glance that
    // stopped being live while out (a timer that ran out, agents that
    // stopped) has no place there any more: a timer that rang is announced
    // as the timer done glance, any other went to Home only. `opening`: the
    // caller opens its card next, so nothing is announced.
    function merge(key, opening) {
        const b = find(key);
        if (!b)
            return;
        if (cardKey === key)
            cardKey = "";
        deck.menu.hide();
        list = list.filter(x => x.key !== key);
        if (deck.indexOf(key) >= 0) {
            jumpHere(key);
            deck.say(deck.labelOf(b) + " returned to the island");
        } else if (opening !== true) {
            if (b.id === "timer" && TimerService.state === "done")
                deck.temps.timerDone();
            else
                deck.say(deck.labelOf(b) + " is on Home only");
        }
    }

    // Grows the bubble `key` into its card, in place (never over an open
    // island view). Opening the other bubble closes the first.
    function openCard(key) {
        if (!has(key) || deck.openView !== "" || deck.appOpen || covered || cardKey === key)
            return;
        deck.menu.hide();
        cardKey = key;
        deck.say(labelOf(key) + ", open in bubble");
    }

    function closeCard() {
        if (cardKey === "")
            return;
        const key = cardKey;
        cardKey = "";
        deck.say(labelOf(key) + ", bubble");
    }

    // The card does not fit beside the pill: the bubble merges and the
    // island opens the card instead (SPEC 2.3.1 fallback).
    function openOnIsland(key) {
        const b = find(key);
        if (!b)
            return;
        merge(key, true);
        deck.open(deck.entryAt(deck.indexOf(key)) ?? {
            key: b.key,
            id: b.id,
            kind: "glance",
            data: null
        });
    }

    // An arrival while the island is busy: { key, glyph, icon, title, ring
    // (kept until dropEar), open: function }. A known key is updated.
    function ear(entry) {
        if (!entry || !entry.key)
            return;
        const i = ears.findIndex(x => x.key === entry.key);
        const next = ears.slice();
        if (i >= 0)
            next[i] = entry;
        else
            next.push(entry);
        ears = next;
    }

    // Sends the ear `key` back behind the island.
    function dropEar(key) {
        ears = ears.filter(x => x.key !== key);
    }

    // The current rect of the bubble `key` in window coordinates
    // ({ x, y, w, h }), or null.
    function rectOf(key) {
        return layer ? layer.rectOf(key) : null;
    }

    // Bubble and ear geometry for frame traces.
    function trace() {
        return layer ? layer.trace() : [];
    }

    // A bubbled glance whose def became unavailable (a call that ended, a
    // player that stopped) leaves its bubble. One tick later: `list` feeds
    // the composition this reacts to, so writing it here would loop.
    function dropGone() {
        const gone = list.filter(b => !deck.defOf(b) || !deck.defOf(b).available);
        if (gone.length === 0)
            return;
        if (gone.some(b => b.key === cardKey))
            cardKey = "";
        list = list.filter(b => !gone.includes(b));
    }

    readonly property Connections lives: Connections {
        target: state.deck.carousel

        function onComposedChanged() {
            Qt.callLater(state.dropGone);
        }
    }
}
