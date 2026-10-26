pragma Singleton

// The Steam Workshop browser through isla-system: Wallpaper Engine videos rated for everyone, searched with a sort, page by page with their previews; Get in Steam opens an item in the Steam client, and the Steam Web API key is kept in the keyring.
import QtQuick
import Quickshell
import qs.services.core
import "words.js" as Words

// Every request goes to isla-system (PROTOCOL.md, "Workshop"), which
// queries IPublishedFileService/QueryFiles with the key from the keyring
// on each search, always for appid 431960, type Video, rating Everyone;
// the key never passes through here after it is saved. Nothing runs until
// the Workshop page shows (show(), hide()), as Wallhaven's. Get never
// downloads: `steam://url/CommunityFilePage/<id>` goes to the Steam
// client (xdg-open, or ISLA_XDG_OPEN, the sandbox's fake), where the user
// subscribes; Steam downloads the item and WorkshopSource lists it.
Singleton {
    id: root

    readonly property var sorts: [["trend", "Trending"], ["popular", "Most popular"], ["recent", "Most recent"]]
    property string query: ""
    property string sort: "trend"
    // {item, title, thumb, broken}
    readonly property ListModel results: ListModel {}
    property int page: 0
    property int lastPage: 0
    property int total: 0
    property bool searching: false
    // The last search's failure code, "" for none; `error` in words.
    property string failure: ""
    // No key: the key form says it, so no error line under it.
    readonly property string error: failure === "" || failure === "noKey" ? "" : Words.searchError(failure, page > 0)
    // A key was found (true until a search or the keyring says otherwise,
    // so the page's line never flashes "Needs your key" while it asks).
    property bool keyed: true
    property bool keyring: true
    readonly property string keyringError: keyring ? "" : Words.noKeyring
    property bool stale: true
    property int generation: 0
    // id -> row; the ids whose preview was asked for ("waiting", "done").
    property var rows: ({})
    property var asked: ({})
    // id -> tiles on screen showing it.
    property var live: ({})
    // Pages in a row that added no row (found()).
    property int emptyPages: 0
    property bool open: false
    readonly property bool hasMore: page > 0 && page < lastPage
    readonly property string opener: Quickshell.env("ISLA_XDG_OPEN") || "xdg-open"

    signal notice(string text)
    // A search found no key: the page opens the key form.
    signal needsKey

    // Searches the first time and after a failure; else the last results
    // stay, once the keyring says the key is still there.
    function show() {
        open = true;
        opening.restart();
        if (stale || (failure !== "" && !searching))
            search();
        else
            probeKeyring();
    }

    function hide() {
        open = false;
        IslaSystem.request("workshopCancel", {}, null);
    }

    // The same words search again after a failure (the error says to).
    function setQuery(words) {
        if (words === query && !stale && failure === "")
            return;
        query = words;
        search();
    }

    function setSort(value) {
        if (value === sort || !sorts.some(s => s[0] === value))
            return;
        sort = value;
        search();
    }

    function search() {
        stale = false;
        fetch(1);
    }

    function loadMore() {
        if (hasMore && !searching && dribble.queue.length === 0)
            fetch(page + 1);
    }

    function reset() {
        dribble.stop();
        dribble.queue = [];
        IslaSystem.request("workshopCancel", {}, null);
        results.clear();
        rows = {};
        asked = {};
        page = 0;
        emptyPages = 0;
        total = 0;
    }

    function fetch(next) {
        const gen = ++generation;
        opening.held = null;
        searching = true;
        failure = "";
        if (next === 1)
            reset();
        if (!IslaSystem.available && IslaSystem.failed) {
            searching = false;
            failure = "helper";
            return;
        }
        IslaSystem.request("workshopSearch", {
            q: query,
            sort: sort,
            page: next
        }, (ok, result) => {
            if (gen !== root.generation)
                return;
            if (!ok)
                return root.failed(String(result));
            if (opening.running)
                opening.held = result;
            else
                root.found(result);
        });
    }

    function failed(code) {
        searching = false;
        failure = code;
        if (code === "noKey") {
            keyed = false;
            needsKey();
        }
    }

    function found(result) {
        searching = false;
        keyed = result.keyed !== false;
        page = result.page;
        lastPage = result.lastPage;
        total = result.total;
        const next = Object.assign({}, rows);
        const fresh = [];
        for (const item of result.items) {
            if (item.id in next)
                continue;
            next[item.id] = results.count + dribble.queue.length + fresh.length;
            fresh.push({
                item: item.id,
                title: String(item.title),
                thumb: "",
                broken: item.preview !== true
            });
        }
        rows = next;
        dribble.queue = dribble.queue.concat(fresh);
        dribble.start();
        // A page of only items already shown (Trending drifts between
        // pages) or filtered out adds no row, so the grid's end never
        // moves into view again: the next one is asked for here, at most
        // three in a row.
        emptyPages = fresh.length > 0 ? 0 : emptyPages + 1;
        if (fresh.length === 0 && emptyPages <= 3)
            Qt.callLater(loadMore);
    }

    // A tile was built for row `index`: its preview, asked for once.
    function showTile(index) {
        const id = results.get(index)?.item;
        if (id)
            live[id] = (live[id] ?? 0) + 1;
        thumb(index);
    }

    function thumb(index) {
        const row = results.get(index);
        if (!row || row.thumb !== "" || row.broken || asked[row.item])
            return;
        const id = row.item;
        asked[id] = "waiting";
        IslaSystem.request("workshopThumb", {
            item: id
        }, (ok, result) => {
            if (result === "cancelled") {
                delete root.asked[id];
                // Its tile came back before the cancel landed, the page
                // still open: ask again.
                if (root.open && root.live[id] > 0 && root.rows[id] !== undefined)
                    root.thumb(root.rows[id]);
                return;
            }
            // A search since (reset) has its own map: an answer from
            // before it never marks the new one's rows as asked.
            if (root.asked[id] === "waiting")
                root.asked[id] = "done";
            const at = root.rows[id];
            if (at === undefined || root.results.get(at)?.item !== id)
                return;
            if (ok)
                root.results.setProperty(at, "thumb", result.path);
            else
                root.results.setProperty(at, "broken", true);
        });
    }

    // A tile went: its preview, still queued, leaves the queue once no
    // tile shows that item (asked again if one comes back).
    function dropThumb(id) {
        live[id] = Math.max(0, (live[id] ?? 1) - 1);
        if (asked[id] === "waiting" && live[id] === 0)
            IslaSystem.request("workshopCancel", {
                item: id
            }, null);
    }

    // A Steam or web link, to the Steam client or the browser.
    function openUrl(url) {
        Quickshell.execDetached([opener, url]);
    }

    // Row `index` in the Steam client, where the user subscribes.
    function get(index) {
        const id = results.get(index)?.item ?? "";
        if (!/^[0-9]{1,20}$/.test(id))
            return;
        openUrl("steam://url/CommunityFilePage/" + id);
        notice("Opened in Steam. Subscribe there, and it shows under Workshop");
    }

    function setKey(key, cb) {
        IslaSystem.request("workshopKey", {
            key: key
        }, (ok, result) => {
            if (!ok) {
                if (result === "keyring")
                    root.keyring = false;
                cb(Words.keyError(result));
                return;
            }
            root.keyed = result.stored;
            cb("");
            root.notice(result.stored ? "API key kept in the keyring" : "API key removed");
            // Without a key the search answers noKey: the form again.
            root.search();
        });
    }

    // Whether a keyring answers and holds a key (the key itself never
    // comes back). A key gone since the last search (removed elsewhere)
    // takes its results with it, and the page asks for one.
    function probeKeyring() {
        IslaSystem.request("workshopKeyring", {}, (ok, result) => {
            if (!ok)
                return;
            root.keyring = result.keyring;
            root.keyed = result.keyed;
            if (!result.keyed && root.results.count > 0) {
                ++root.generation;
                root.searching = false;
                root.reset();
                root.failed("noKey");
            }
        });
    }

    // The page's open motion: a reply landing during it waits for its end.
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

    // New results join the grid one row (4) per tick while rows wait.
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
