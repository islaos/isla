pragma ComponentBehavior: Bound

// One Wallhaven search request and its reply: the first page clears the grid, a later page adds to it, and a reply from an older search is ignored.
import QtQuick
import qs.services.core
import "words.js" as Words

QtObject {
    id: root

    // The Wallhaven singleton, whose state a reply fills, and its grid parts.
    required property var wh
    required property var feed
    required property var tiles

    function fetch(next) {
        const gen = ++wh.generation;
        feed.discard();
        wh.searching = true;
        wh.failure = "";
        if (next === 1)
            clear();
        if (!IslaSystem.available && IslaSystem.failed) {
            wh.searching = false;
            wh.failedMore = false;
            wh.failure = "helper";
            return;
        }
        IslaSystem.request("wallhavenSearch", wh.filters.args(next, wh.seed), (ok, result) => {
            if (gen !== wh.generation)
                return;
            if (!ok) {
                wh.searching = false;
                wh.failedMore = next > 1;
                wh.failure = String(result);
                return;
            }
            // Tiles built while the card grows would stall its motion on
            // a slow CPU: a reply that lands then waits for it to end (the
            // loading state stays until then).
            if (!feed.hold(result))
                root.found(result);
        });
    }

    // A new search: the old results and their thumbnails still queued go.
    function clear() {
        feed.clear();
        IslaSystem.request("wallhavenCancel", {}, null);
        wh.results.clear();
        tiles.reset();
        wh.page = 0;
        wh.total = 0;
        wh.seed = "";
    }

    function found(result) {
        wh.searching = false;
        wh.keyed = result.keyed;
        wh.page = result.page;
        wh.lastPage = result.lastPage;
        wh.total = result.total;
        wh.seed = result.seed;
        feed.add(tiles.fresh(result.items, feed.queue.length, item => ({
                    wallpaper: item.id,
                    pixels: item.width + "x" + item.height,
                    purity: item.purity,
                    category: item.category,
                    size: item.size,
                    type: item.type,
                    thumb: "",
                    broken: false
                })));
    }
}
