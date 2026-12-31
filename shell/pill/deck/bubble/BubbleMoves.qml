// Moves between the carousel and the bubbles: detach, pull release, merge and the island fallback.
import QtQuick
import qs.services.island

QtObject {
    id: moves

    required property var bubbles

    // Detaches the entry `key` into a bubble, budding from the pill's side
    // edge (`how` "pull": from the pulled bud); false when refused.
    function detach(key, how) {
        const why = bubbles.reason(key);
        if (why !== "") {
            bubbles.deck.say(why);
            return false;
        }
        const e = bubbles.deck.entryAt(bubbles.deck.indexOf(key));
        const side = bubbles.list.some(b => b.side === "r") ? "l" : "r";
        const wasCurrent = bubbles.deck.currentKey === key;
        bubbles.deck.menu.hide();
        if (wasCurrent)
            bubbles.deck.carousel.keepNext = "home";
        bubbles.list = bubbles.list.concat([
            {
                key: key,
                id: e.id,
                kind: e.kind,
                data: e.data,
                side: side,
                from: how === "pull" ? "pull" : "edge"
            }
        ]);
        const popped = side === "r" ? qsTrId("pill.bubbleMoves.poppedOutAsABubble") : qsTrId("pill.bubbleMoves.poppedOutAsABubbleOn");
        bubbles.deck.say(popped.arg(bubbles.deck.labelOf(e)));
        return true;
    }

    // The pull was let go: past 36 px it detaches, else the bud retracts.
    function pullEnd(cancelled) {
        const key = bubbles.pullKey;
        const ok = key !== "" && !cancelled && bubbles.pullDy >= bubbles.pinAt && detach(key, "pull");
        bubbles.pullKey = "";
        bubbles.pullDx = 0;
        bubbles.pullDy = 0;
        return ok;
    }

    // Puts the bubble `key` back in the carousel at its place; the pager
    // crossfades to it while the bubble sinks into the pill. A glance that
    // stopped being live while out (a timer that ran out) has no place there any more: a timer that rang is announced
    // as the timer done glance, any other went to Home only. `opening`: the
    // caller opens its card next, so nothing is announced.
    function merge(key, opening) {
        const b = bubbles.find(key);
        if (!b)
            return;
        if (bubbles.cardKey === key)
            bubbles.cardKey = "";
        bubbles.deck.menu.hide();
        bubbles.list = bubbles.list.filter(x => x.key !== key);
        if (bubbles.deck.indexOf(key) >= 0) {
            bubbles.jumpHere(key);
            bubbles.deck.say(qsTrId("pill.bubbleMoves.returnedToTheIsland").arg(bubbles.deck.labelOf(b)));
        } else if (opening !== true) {
            if (b.id === "timer" && TimerService.state === "done")
                bubbles.deck.temps.timerDone();
            else
                bubbles.deck.say(qsTrId("pill.bubbleMoves.isOnHomeOnly").arg(bubbles.deck.labelOf(b)));
        }
    }

    // The card does not fit beside the pill: the bubble merges and the
    // island opens the card instead (SPEC 2.3.1 fallback).
    function openOnIsland(key) {
        const b = bubbles.find(key);
        if (!b)
            return;
        merge(key, true);
        bubbles.deck.open(bubbles.deck.entryAt(bubbles.deck.indexOf(key)) ?? {
            key: b.key,
            id: b.id,
            kind: "glance",
            data: null
        });
    }
}
