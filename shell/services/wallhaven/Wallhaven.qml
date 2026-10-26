pragma Singleton

// Wallhaven through isla-system: the search and its filters, the results page by page with their thumbnails, a download into the wallpaper folder (then set as the wallpaper), and the API key kept in the keyring.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.wallpaper
import "words.js" as Words

// Every request goes to isla-system (packages/isla-system/PROTOCOL.md,
// "Wallhaven"), which runs curl and reads the key from the keyring on each
// search; the key never passes through here after it is saved. Nothing
// runs until the Wallhaven page shows: it calls show(), which searches
// the first time and after a failure, and hide(), which drops the
// thumbnails still waiting. The results stay for the next
// visit; a tile asks for its thumbnail when it is created (GridView: only
// the tiles in view and its cache), each one once.
Singleton {
    id: root

    readonly property SearchFilters filters: SearchFilters {}
    // The output a Set as wallpaper aims at, "" for every output; the
    // Wallpaper page passes its own when it opens this page.
    property string target: ""
    // {wallpaper, pixels ("3840x2160"), purity, category, size, type, thumb, broken}
    readonly property ListModel results: ListModel {}
    property int page: 0
    property int lastPage: 0
    property int total: 0
    property bool searching: false
    // The last search's failure in words, "" for none.
    property string error: ""
    // The last search found a key in the keyring.
    property bool keyed: false
    // A keyring answered the last probe (true until one says otherwise).
    property bool keyring: true
    readonly property string keyringError: keyring ? "" : Words.noKeyring
    // The id being downloaded, "" for none.
    property string busy: ""
    // Nothing searched yet.
    property bool stale: true

    property string seed: ""
    property int generation: 0
    // id -> row, the ids whose thumbnail was asked for, and the tiles on
    // screen per id.
    property var rows: ({})
    property var asked: ({})
    property var live: ({})
    // The page is open (show() to hide()): a cancelled thumbnail is asked
    // for again only then, never while the page animates out.
    property bool open: false

    readonly property bool hasMore: page > 0 && page < lastPage
    readonly property string summary: filters.summary(keyed)

    // A toast for the page ("Saved to ~/Pictures/wallpapers").
    signal notice(string text)

    // Searches the first time, and again after a failure; otherwise the
    // last results stay.
    function show() {
        open = true;
        opening.restart();
        if (stale || (error !== "" && !searching))
            search();
    }

    // The target goes back to every output: the Wallpaper page sets its
    // own each time it opens this page.
    function hide() {
        open = false;
        target = "";
        IslaSystem.request("wallhavenCancel", {}, null);
    }

    // Changes one filter (or the words) and searches again from page 1;
    // the same value searches again after a failure (the error says to).
    function change(name, value) {
        if (filters[name] === value && error === "")
            return;
        filters[name] = value;
        search();
    }

    function search() {
        stale = false;
        fetch(1);
    }

    function loadMore() {
        // Not while a page still joins the grid (its first row alone
        // reads as the grid's end).
        if (hasMore && !searching && dribble.queue.length === 0)
            fetch(page + 1);
    }

    function fetch(next) {
        const gen = ++generation;
        opening.held = null;
        searching = true;
        error = "";
        if (next === 1) {
            dribble.stop();
            dribble.queue = [];
            // The old results' thumbnails still queued go too.
            IslaSystem.request("wallhavenCancel", {}, null);
            results.clear();
            rows = {};
            asked = {};
            page = 0;
            total = 0;
            seed = "";
        }
        if (!IslaSystem.available && IslaSystem.failed) {
            searching = false;
            error = Words.searchError("helper");
            return;
        }
        IslaSystem.request("wallhavenSearch", filters.args(next, seed), (ok, result) => {
            if (gen !== root.generation)
                return;
            if (!ok) {
                root.searching = false;
                root.error = Words.searchError(result, next > 1);
                return;
            }
            // Tiles built while the card grows would stall its motion on
            // a slow CPU: a reply that lands then waits for it to end (the
            // loading state stays until then).
            if (opening.running)
                opening.held = result;
            else
                root.found(result);
        });
    }

    function found(result) {
        searching = false;
        keyed = result.keyed;
        page = result.page;
        lastPage = result.lastPage;
        total = result.total;
        seed = result.seed;
        const next = Object.assign({}, rows);
        const fresh = [];
        for (const item of result.items) {
            if (item.id in next)
                continue;
            next[item.id] = results.count + dribble.queue.length + fresh.length;
            fresh.push({
                wallpaper: item.id,
                pixels: item.width + "x" + item.height,
                purity: item.purity,
                category: item.category,
                size: item.size,
                type: item.type,
                thumb: "",
                broken: false
            });
        }
        rows = next;
        dribble.queue = dribble.queue.concat(fresh);
        dribble.start();
    }

    // Row `index`'s thumbnail, asked for once; its path lands in `thumb`.
    // `asked[id]` is "waiting" until isla-system answers, then "done".
    function thumb(index) {
        const item = results.get(index);
        if (!item || item.thumb !== "" || item.broken || asked[item.wallpaper])
            return;
        const id = item.wallpaper;
        asked[id] = "waiting";
        IslaSystem.request("wallhavenThumb", {
            wallpaper: id
        }, (ok, result) => {
            if (result === "cancelled") {
                delete root.asked[id];
                // Its tile came back before the cancel landed, the page
                // still open: ask again.
                if (root.open && root.live[id] > 0 && root.rows[id] !== undefined)
                    root.thumb(root.rows[id]);
                return;
            }
            if (root.asked[id] === "waiting")
                root.asked[id] = "done";
            const row = root.rows[id];
            if (row === undefined || root.results.get(row)?.wallpaper !== id)
                return;
            if (ok)
                root.results.setProperty(row, "thumb", result.path);
            else
                root.results.setProperty(row, "broken", true);
        });
    }

    // A tile went (scrolled away, a new search): its thumbnail, still
    // queued, leaves the queue, so the tiles in view are not kept waiting
    // behind it. It is asked for again if the tile comes back.
    function showTile(index) {
        const id = results.get(index)?.wallpaper;
        if (id)
            live[id] = (live[id] ?? 0) + 1;
        thumb(index);
    }

    function dropThumb(id) {
        live[id] = Math.max(0, (live[id] ?? 1) - 1);
        if (asked[id] === "waiting" && live[id] === 0)
            IslaSystem.request("wallhavenCancel", {
                wallpaper: id
            }, null);
    }

    // Downloads row `index` into the wallpaper folder; `apply` then sets
    // it on the target of that moment, unless Isla's wallpaper is off.
    function download(index, apply) {
        const item = results.get(index);
        if (!item || busy !== "")
            return;
        const output = target;
        busy = item.wallpaper;
        IslaSystem.request("wallhavenDownload", {
            wallpaper: item.wallpaper,
            dir: Wallpaper.dir
        }, (ok, result) => {
            root.busy = "";
            if (ok)
                root.downloaded(result.path, apply, output);
            else
                root.notice(Words.downloadError(result));
        });
    }

    function downloaded(path, apply, output) {
        Wallpaper.refresh();
        const saved = "Saved to " + Wallpaper.dirLabel;
        if (!apply)
            notice(saved);
        else if (!Wallpaper.enabled)
            notice(saved + ". Isla's wallpaper is off, so it was not set.");
        else if (Wallpaper.set(path, output))
            notice(("Wallpaper set " + Words.where(output, Wallpaper.outputs.length)).trim());
        else
            notice(saved + ". The monitor it was for is gone, so it was not set.");
    }

    // Saves the key in the keyring ("" removes it), then searches again
    // with it. cb(error words, "" when it worked).
    function setKey(key, cb) {
        IslaSystem.request("wallhavenKey", {
            key: key
        }, (ok, result) => {
            if (!ok) {
                if (result === "keyring")
                    root.keyring = false;
                cb(Words.keyError(result));
                return;
            }
            root.keyed = result.stored;
            if (!result.stored && root.filters.nsfw)
                root.filters.nsfw = false;
            cb("");
            root.notice(result.stored ? "API key kept in the keyring" : "API key removed");
            root.search();
        });
    }

    // Whether a keyring answers, asked when the key form opens (the key
    // itself never comes back); `keyring` false greys out Save.
    function probeKeyring() {
        IslaSystem.request("wallhavenKeyring", {}, (ok, result) => {
            if (!ok)
                return;
            root.keyring = result.keyring;
            // The key went away (removed elsewhere, no keyring): NSFW
            // results already shown go with it.
            const lost = root.keyed && !result.keyed;
            root.keyed = result.keyed;
            if (lost && root.filters.nsfw)
                root.search();
        });
    }

    // The page's open motion (the card's springs, about half a second).
    Timer {
        id: opening

        property var held: null

        interval: 500
        onTriggered: {
            const result = held;
            held = null;
            if (result)
                root.found(result);
        }
    }

    // New results join the grid one row (4) per tick, so a page of tiles
    // is built over a few frames instead of in one (a stall on a slow
    // CPU). Runs only while rows wait.
    Timer {
        id: dribble

        property var queue: []

        interval: 16
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            for (const row of queue.slice(0, 4))
                root.results.append(row);
            queue = queue.slice(4);
            if (queue.length === 0)
                stop();
        }
    }
}
