pragma ComponentBehavior: Bound

// How the layer follows the deck: it makes, sinks and removes the bubbles, and makes, chains and removes the ears.
import QtQuick

Item {
    id: flow

    required property var owner
    required property Component bubbleMaker
    required property Component earMaker

    function makeBubble(key, id, side) {
        return flow.bubbleMaker.createObject(flow.owner.bubbleHost, {
            key: key,
            entryId: id,
            side: side
        });
    }

    // Follows the state: new bubbles bud (from the pull or the pill's
    // edge) and fly to their slot; gone ones sink into the pill.
    function syncBubbles() {
        const st = flow.owner.deck.bubbles;
        const next = {};
        for (const b of st.list) {
            let it = flow.owner.bubbles[b.key];
            if (!it || it.sinking) {
                it = makeBubble(b.key, b.id, b.side);
                it.moves.budFromEdge();
            }
            if (it.mode === "bud")
                it.moves.fly();
            next[b.key] = it;
        }
        const pk = st.pullKey;
        if (pk !== "" && !next[pk] && st.canBubble(pk)) {
            let it = flow.owner.bubbles[pk];
            if (!it || it.sinking) {
                const e = flow.owner.deck.entryAt(flow.owner.deck.indexOf(pk));
                it = makeBubble(pk, e.id, st.list.some(b => b.side === "r") ? "l" : "r");
                it.moves.pose();
            }
            next[pk] = it;
        }
        const out = [];
        for (const key in flow.owner.bubbles) {
            const it = flow.owner.bubbles[key];
            if (next[key] === it)
                continue;
            it.moves.sink(it.mode === "bud" ? "retract" : "merge");
            out.push(it);
        }
        flow.owner.bubbles = next;
        if (out.length > 0)
            flow.owner.leaving = flow.owner.leaving.concat(out);
    }

    function removeBubble(it) {
        flow.owner.leaving = flow.owner.leaving.filter(b => b !== it);
        if (Object.values(flow.owner.bubbles).includes(it))
            return;
        it.destroy();
    }

    function syncEars() {
        const next = {};
        let order = flow.owner.earItems.slice();
        for (const e of flow.owner.oneEar ? flow.owner.deck.bubbles.ears.slice(-1) : flow.owner.deck.bubbles.ears) {
            let it = flow.owner.ears[e.key];
            if (it && it.phase !== "out") {
                it.entry = e;
            } else {
                it = flow.earMaker.createObject(flow.owner.earHost, {
                    entry: e
                });
                order.push(it);
            }
            next[e.key] = it;
        }
        const gone = Object.keys(flow.owner.ears).filter(key => next[key] !== flow.owner.ears[key]).map(key => flow.owner.ears[key]);
        flow.owner.ears = next;
        chain(order);
        // After the chain: an ear removed at once (clicked, frozen) must
        // not be chained back in.
        for (const it of gone)
            it.exit();
    }

    function chain(order) {
        for (let i = 0; i < order.length; i++)
            order[i].prev = i > 0 ? order[i - 1] : null;
        flow.owner.earItems = order;
    }

    // An ear finished going back (`swallow`: the island takes it in with a
    // small swell) or was clicked away.
    function removeEar(it, swallow) {
        if (swallow && it.atPill)
            flow.owner.deck.bubbles.swallowed();
        chain(flow.owner.earItems.filter(e => e !== it));
        it.destroy();
    }

    function clickEar(it) {
        const open = it.entry.open;
        flow.owner.deck.bubbles.closeCard();
        it.now = true;
        if (flow.owner.ears[it.key] === it)
            flow.owner.deck.bubbles.dropEar(it.key);
        else
            it.exit();
        if (typeof open === "function")
            open();
    }
}
