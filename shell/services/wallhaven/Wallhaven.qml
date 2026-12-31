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
    // The last search's failure code, "" for none, and whether it was a next page; `error` in words.
    property string failure: ""
    property bool failedMore: false
    readonly property string error: failure === "" ? "" : Words.searchError(failure, failedMore)
    // The last search found a key in the keyring.
    property bool keyed: false
    // A keyring answered the last probe (true until one says otherwise).
    property bool keyring: true
    readonly property string keyringError: keyring ? "" : Words.noKeyring()
    // The id being downloaded, "" for none.
    property string busy: ""
    // Nothing searched yet.
    property bool stale: true

    property string seed: ""
    property int generation: 0
    // id -> row, the ids whose thumbnail was asked for, and the tiles on
    // screen per id.
    property alias rows: thumbs.rows
    property alias asked: thumbs.asked
    property alias live: thumbs.live
    // The page is open (show() to hide()): a cancelled thumbnail is asked
    // for again only then, never while the page animates out.
    property alias open: thumbs.open

    readonly property bool hasMore: page > 0 && page < lastPage
    readonly property string summary: filters.summary(keyed)

    // A toast for the page ("Saved to ~/Pictures/wallpapers").
    signal notice(string text)

    // Searches the first time, and again after a failure; otherwise the
    // last results stay.
    function show() {
        open = true;
        grid.begin();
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
        if (hasMore && !searching && grid.queue.length === 0)
            fetch(page + 1);
    }

    readonly property var fetch: finder.fetch
    readonly property var found: finder.found
    readonly property var download: saver.download
    readonly property var setKey: keys.setKey
    readonly property var probeKeyring: keys.probeKeyring

    readonly property var showTile: thumbs.show
    readonly property var thumb: thumbs.thumb
    readonly property var dropThumb: thumbs.drop

    WallhavenSearch {
        id: finder

        wh: root
        feed: grid
        tiles: thumbs
    }

    WallhavenSave {
        id: saver

        wh: root
    }

    WallhavenKeyring {
        id: keys

        wh: root
    }

    GridFeed {
        id: grid

        model: root.results
        onReleased: result => finder.found(result)
    }

    ThumbTiles {
        id: thumbs

        model: root.results
        idField: "wallpaper"
        prefix: "wallhaven"
    }
}
