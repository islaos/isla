// Builds one island's carousel: live activities first, the user's glances, temporary glances after their origin, Pendentes last.
.pragma library

// defs: { name, available, liveRank } per GlanceDef. order, hidden: glance
// names (IslaState.glanceOrder, glanceHidden). bubbled: names out in
// bubbles. temps: temporary entries { key, id, kind: "temp", data, after }
// in arrival order, `after` the key of the entry they arrived on.
// Returns entries { key, id, kind, data }; Início is always there.
function compose(defs, order, hidden, bubbled, temps) {
    const list = [];
    for (const entry of lives(defs, bubbled).concat(statics(defs, order, hidden, bubbled))) {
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
    return live.map(d => entryFor(d, "live"));
}

// The user's glances in order; Início first unless placed.
function statics(defs, order, hidden, bubbled) {
    const names = order.includes("home") ? order : ["home"].concat(order);
    const out = [];
    for (const name of names) {
        const d = defs.find(x => x.name === name);
        if (!d || d.liveRank > 0 || !d.available || bubbled.includes(name))
            continue;
        if (name === "home")
            out.push(entryFor(d, "home"));
        else if (!hidden.includes(name))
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
