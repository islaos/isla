// The Wallpaper page's local search: which entries of the grid shown hold every word typed in their name, title or tags, and the fewest ListModel edits that show them.
.pragma library

// The words an entry is found by, lower case: a Workshop item's come
// ready from isla-system (`search`), the folder's from its lister; a
// shader's (four of them) are made here.
function words(entry) {
    if (typeof entry.search === "string")
        return entry.search;
    return [entry.name, entry.title].filter(p => typeof p === "string").join(" ").toLowerCase();
}

// An entry's tile identity: a Workshop item by id, library and video (a
// new path is another tile), anything else by its path or shader name.
function key(entry) {
    return entry.id !== undefined ? entry.id + "|" + (entry.library ?? "") + "|" + (entry.path ?? "") : String(entry.path ?? entry.name);
}

// `list` read once, as plain JS ({key, words, entry} each): a QML list
// property converts each entry again at every read (about 1 ms per hundred
// Workshop items), so a keystroke must never walk it.
function prepare(list) {
    const out = [];
    for (let i = 0; i < list.length; i++) {
        const entry = list[i];
        out.push({
            key: key(entry),
            words: words(entry),
            entry: entry
        });
    }
    return out;
}

// The entries of `prepared` that hold every word of `query` (all of them
// with none): `rows`, their [{key}] in order, and `byKey`, key -> entry.
function wanted(prepared, query) {
    const terms = String(query ?? "").toLowerCase().split(/\s+/).filter(t => t !== "");
    const rows = [];
    const byKey = Object.create(null);
    for (let i = 0; i < prepared.length; i++) {
        const p = prepared[i];
        let match = true;
        for (let t = 0; t < terms.length && match; t++)
            match = p.words.includes(terms[t]);
        // A key twice (never from isla-system, which lists an id once)
        // shows once: rows are keyed.
        if (!match || byKey[p.key] !== undefined)
            continue;
        byKey[p.key] = p.entry;
        rows.push({
            key: p.key
        });
    }
    return {
        rows: rows,
        byKey: byKey
    };
}

// The keys of `rows` as an object index (Qt 6.11's V4 builds a Set of two
// thousand strings about ten times slower than this).
function index(rows) {
    const out = Object.create(null);
    for (let i = 0; i < rows.length; i++)
        out[rows[i].key] = true;
    return out;
}

// The model's rows that `keep` (an index) drops, removed in runs from the
// end; the mirror `rows` ({key} per row) loses them too.
function prune(model, rows, keep) {
    for (let i = rows.length - 1; i >= 0;) {
        if (keep[rows[i].key]) {
            i--;
            continue;
        }
        let from = i;
        while (from > 0 && !keep[rows[from - 1].key])
            from--;
        model.remove(from, i - from + 1);
        rows.splice(from, i - from + 1);
        i = from - 1;
    }
}

// Makes ListModel `model` show `want` ({key} each) with removes, inserts
// and moves only; `state.rows` is the rows it holds now, a mirror changed
// in place (so nothing reads the model back): a row whose key stays keeps
// its delegate.
function sync(model, state, want) {
    const rows = state.rows;
    prune(model, rows, index(want));
    // Nothing kept (another source, the first listing): one append.
    if (rows.length === 0) {
        if (want.length > 0)
            model.append(want);
        state.rows = want;
        return;
    }
    const kept = index(rows);
    for (let i = 0; i < want.length; i++) {
        const k = want[i].key;
        if (!kept[k]) {
            // A run of new rows goes in as one insert (one model signal).
            let end = i + 1;
            while (end < want.length && !kept[want[end].key])
                end++;
            const run = want.slice(i, end);
            model.insert(i, run);
            rows.splice(i, 0, ...run);
            i = end - 1;
        } else if (rows[i].key !== k) {
            let j = i + 1;
            while (rows[j].key !== k)
                j++;
            model.move(j, i, 1);
            rows.splice(i, 0, rows.splice(j, 1)[0]);
        }
    }
}
