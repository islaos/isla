pragma ComponentBehavior: Bound

// The thumbnails of a result grid (Wallhaven, Workshop): each row's preview is asked from isla-system once, when its tile is built, and a tile that goes leaves the queue unless another shows the same item.
import QtQuick

QtObject {
    id: root

    // The grid's rows; each has `thumb`, `broken` and the `idField`.
    required property ListModel model
    // The row field holding the item id, also the request's argument name.
    required property string idField
    // The isla-system command prefix ("wallhaven": wallhavenThumb, wallhavenCancel).
    required property string prefix
    // The page is open: a cancelled thumbnail is asked for again only then, never while the page animates out.
    property bool open: false
    // id -> row, the ids whose preview was asked for ("waiting", "done"), and the tiles on screen per id.
    property var rows: ({})
    property var asked: ({})
    property var live: ({})

    // A new search: the old rows and asks go.
    function reset() {
        rows = {};
        asked = {};
    }

    // The rows of `items` not shown yet (a drifting page repeats some), made by `make(item)`; `queued` rows already wait to join the grid.
    function fresh(items, queued, make) {
        const next = Object.assign({}, rows);
        const out = [];
        for (const item of items) {
            if (item.id in next)
                continue;
            next[item.id] = model.count + queued + out.length;
            out.push(make(item));
        }
        rows = next;
        return out;
    }

    // A tile was built for row `index`: its preview, asked for once.
    function show(index) {
        const id = model.get(index)?.[idField];
        if (id)
            live[id] = (live[id] ?? 0) + 1;
        thumb(index);
    }

    // Row `index`'s thumbnail; its path lands in `thumb`. `asked[id]` is "waiting" until isla-system answers, then "done".
    function thumb(index) {
        const row = model.get(index);
        if (!row || row.thumb !== "" || row.broken || asked[row[idField]])
            return;
        const id = row[idField];
        asked[id] = "waiting";
        IslaSystem.request(prefix + "Thumb", { // i18n: not text
            [idField]: id
        }, (ok, result) => root.answered(id, ok, result));
    }

    // Its tile came back before the cancel landed, the page still open: ask again.
    function cancelled(id) {
        delete asked[id];
        if (open && live[id] > 0 && rows[id] !== undefined)
            thumb(rows[id]);
    }

    function answered(id, ok, result) {
        if (result === "cancelled") {
            cancelled(id);
            return;
        }
        // A search since (reset) has its own map: an answer from before it never marks the new one's rows as asked.
        if (asked[id] === "waiting")
            asked[id] = "done";
        const at = rows[id];
        if (at === undefined || model.get(at)?.[idField] !== id)
            return;
        model.setProperty(at, ok ? "thumb" : "broken", ok ? result.path : true);
    }

    // A tile went (scrolled away, a new search): its thumbnail, still queued, leaves the queue once no tile shows that item, so the tiles in view are not kept waiting behind it. It is asked for again if the tile comes back.
    function drop(id) {
        live[id] = Math.max(0, (live[id] ?? 1) - 1);
        if (asked[id] === "waiting" && live[id] === 0)
            IslaSystem.request(prefix + "Cancel", { // i18n: not text
                [idField]: id
            }, null);
    }
}
