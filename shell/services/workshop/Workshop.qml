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

    readonly property var sorts: [["trend", qsTrId("workshop.workshop.trending")], ["popular", qsTrId("workshop.workshop.mostPopular")], ["recent", qsTrId("workshop.workshop.mostRecent")]]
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
    readonly property string keyringError: keyring ? "" : Words.noKeyring()
    property bool stale: true
    property int generation: 0
    // id -> row; the ids whose preview was asked for ("waiting", "done").
    property alias rows: thumbs.rows
    property alias asked: thumbs.asked
    // id -> tiles on screen showing it.
    property alias live: thumbs.live
    // Pages in a row that added no row (found()).
    property int emptyPages: 0
    property alias open: thumbs.open
    readonly property bool hasMore: page > 0 && page < lastPage
    readonly property string opener: Quickshell.env("ISLA_XDG_OPEN") || "xdg-open" // i18n: not text

    signal notice(string text)
    // A search found no key: the page opens the key form.
    signal needsKey

    // Searches the first time and after a failure; else the last results
    // stay, once the keyring says the key is still there.
    function show() {
        open = true;
        grid.begin();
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
        if (hasMore && !searching && grid.queue.length === 0)
            fetch(page + 1);
    }

    readonly property var reset: finder.reset
    readonly property var fetch: finder.fetch
    readonly property var failed: finder.failed
    readonly property var found: finder.found

    readonly property var showTile: thumbs.show
    readonly property var thumb: thumbs.thumb
    readonly property var dropThumb: thumbs.drop

    // A Steam or web link, to the Steam client or the browser.
    function openUrl(url) {
        AppLaunch.run([opener, url]);
    }

    // Row `index` in the Steam client, where the user subscribes.
    function get(index) {
        const id = results.get(index)?.item ?? "";
        if (!/^[0-9]{1,20}$/.test(id))
            return;
        openUrl("steam://url/CommunityFilePage/" + id);
        notice(qsTrId("workshop.workshop.openedInSteamSubscribeThere"));
    }

    readonly property var setKey: keys.setKey
    readonly property var probeKeyring: keys.probeKeyring

    WorkshopFetch {
        id: finder

        wk: root
        feed: grid
        tiles: thumbs
    }

    WorkshopKey {
        id: keys

        wk: root
    }

    GridFeed {
        id: grid

        model: root.results
        onReleased: result => finder.found(result)
    }

    ThumbTiles {
        id: thumbs

        model: root.results
        idField: "item"
        prefix: "workshop"
    }
}
