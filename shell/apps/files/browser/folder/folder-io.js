// The folder model's talks with the core: reading a listing in parts and reordering it in place.
.pragma library

// A failed read leaves an empty listing and its message.
function fail(model, result) {
    model.error = String(result);
    model.listing = "";
    model.raw = [];
    model.ordered = [];
    model.entries = [];
}

// The last part of a read arrived: take the listing, or reorder it first when the sort changed meanwhile.
function land(model, result, got, asked, reload) {
    for (const entry of result.entries)
        got.push(entry);
    model.error = "";
    model.listing = result.listing;
    model.sortedAs = asked;
    model.raw = got;
    model.ordered = got;
    model.free = result.free || 0;
    model.total = result.total || 0;
    model.writable = result.writable === true;
    if (asked !== model.sortName()) {
        model.pendingLoaded = reload;
        model.resort();
        return false;
    }
    model.refilter();
    return true;
}

// Asks the core for `newPath`; older replies are dropped so fast navigation never shows a stale folder.
function load(model, files, newPath) {
    // A listing not yet announced is read again as what it was.
    const reload = newPath === model.path && (model.pendingLoaded !== null ? model.pendingLoaded : model.revision > 0);
    if (!reload) {
        model.path = newPath;
        model.entries = [];
        model.raw = [];
        model.ordered = [];
        model.listing = "";
        model.error = "";
    }
    model.loading = true;
    const asked = model.sortName();
    // About half a millisecond of parsing per part.
    const args = {
        "path": newPath,
        "hidden": model.hidden,
        "sort": model.sortArg(),
        "keep": true,
        "page": 250
    };
    // The entries so far, each part's added in its own turn.
    const got = [];
    if (model.listing !== "")
        args.replaces = model.listing;
    const id = files.request("list", args, (ok, result) => {
        if (id !== model.pendingId)
            return;
        model.loading = false;
        model.pendingLoaded = null;
        if (ok && !land(model, result, got, asked, reload))
            return;
        if (!ok)
            fail(model, result);
        model.announce(reload);
    }, part => {
        if (id === model.pendingId)
            for (const entry of part)
                got.push(entry);
    });
    model.pendingId = id;
}

// A reorder reply: the listing in the new order, or a fresh read when the core lost or changed it.
function reordered(model, kept, ok, result) {
    const raw = model.raw;
    if (kept !== model.listing)
        return;
    if (!ok || result.order.length !== raw.length) {
        // A read in flight sorts its own listing when it lands.
        if (!model.loading)
            model.reload();
        return;
    }
    model.ordered = result.order.map(i => raw[i]);
    model.refilter();
    if (model.pendingLoaded !== null) {
        const reload = model.pendingLoaded;
        model.pendingLoaded = null;
        model.announce(reload);
    }
}

// The listing in the current sort, from the core's kept copy.
function resort(model, files) {
    if (model.listing === "" || model.sortName() === model.sortedAs)
        return;
    model.sortedAs = model.sortName();
    const kept = model.listing;
    const id = files.request("sort", {
        "listing": kept,
        "sort": model.sortArg()
    }, (ok, result) => {
        if (id === model.sortId)
            reordered(model, kept, ok, result);
    });
    model.sortId = id;
}
