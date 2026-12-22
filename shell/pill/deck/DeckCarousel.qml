// The deck's carousel: live activities first, Home and the glances put in the pill, temporary glances after their origin, Pending last; applied keeping the glance on screen.
import QtQuick
import qs.glances
import qs.services.state

// Rebuilt whenever a dependency changes. The first build waits for the
// deck's start (`started`): reading every def's `available` creates the
// singletons behind them, which settle their own state while the binding
// runs and would make it loop.
QtObject {
    id: carousel

    required property var deck

    property bool started: false
    // The key to stay on through the next rebuild when the one on screen
    // leaves it (a detached glance hands the pill to Home at once, as the
    // mock's compose(keep) does).
    property string keepNext: ""

    readonly property var composed: !started ? [] : compose(Glances.defs.map(d => ({
                name: d.name,
                available: d.available,
                liveRank: d.liveRank
            })), IslaState.glanceOrder, IslaState.glancePill, deck.bubbles.names, deck.temps.list)

    // defs: { name, available, liveRank } per GlanceDef. order: glance
    // names (IslaState.glanceOrder); pill: the static glances shown in the
    // pill (IslaState.glancePill), the others are on Home only. bubbled:
    // names out in bubbles. temps: temporary entries { key, id, kind:
    // "temp", data, after } in arrival order, `after` the key of the entry
    // they arrived on. Returns entries { key, id, kind, data }; Home is
    // always there.
    function compose(defs, order, pill, bubbled, temps) {
        const list = [];
        for (const entry of lives(defs, bubbled).concat(statics(defs, order, pill, bubbled))) {
            list.push(entry);
            for (const t of temps)
                if (t.after === entry.key)
                    list.push(t);
        }
        for (const t of temps)
            if (!list.includes(t))
                list.push(t);
        const pending = defs.find(d => d.name === "pending" && d.available);
        if (pending)
            list.push(entryFor(pending, "pending"));
        return list;
    }

    // Live activities by rank, highest first.
    function lives(defs, bubbled) {
        const live = defs.filter(d => d.liveRank > 0 && d.available && !bubbled.includes(d.name));
        live.sort((a, b) => b.liveRank - a.liveRank);
        return live.map(d => entryFor(d, "live")); // i18n: not text
    }

    // Home and the user's pill glances in order; Home first unless placed.
    function statics(defs, order, pill, bubbled) {
        const names = order.includes("home") ? order : ["home"].concat(order);
        const out = [];
        for (const name of names) {
            const d = defs.find(x => x.name === name);
            if (!d || d.liveRank > 0 || !d.available || bubbled.includes(name))
                continue;
            if (name === "home")
                out.push(entryFor(d, "home"));
            else if (pill.includes(name))
                out.push(entryFor(d, "glance"));
        }
        return out;
    }

    function entryFor(def, kind) {
        return {
            key: def.name,
            id: def.name,
            kind: kind,
            data: null
        };
    }

    // Replaces the deck's entries, keeping the glance on screen where it is.
    function apply(list) {
        const d = deck;
        const keep = list.some(e => e.key === keepNext) ? keepNext : d.currentKey;
        keepNext = "";
        const was = d.index;
        d.entries = list;
        // A plugin turned off takes its open card with it.
        if (d.openView === "glance" && d.openEntry && !d.defOf(d.openEntry))
            d.close("gone");
        let i = list.findIndex(e => e.key === keep);
        if (i < 0)
            i = Math.min(was, list.length - 1);
        i = Math.max(0, i);
        const shift = i - was;
        d.index = i;
        if (shift !== 0) {
            d.pos.value += shift;
            d.pos.target += shift;
        }
    }

    onComposedChanged: apply(composed)
}
