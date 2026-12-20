pragma ComponentBehavior: Bound

// One Workshop search request and its reply: the first page clears the grid, a later page adds to it, and a reply from an older search is ignored; a page that adds no row asks for the next.
import QtQuick
import qs.services.core
import "words.js" as Words

QtObject {
    id: root

    // The Workshop singleton, whose state a reply fills, and its grid parts.
    required property var wk
    required property var feed
    required property var tiles

    function reset() {
        feed.clear();
        IslaSystem.request("workshopCancel", {}, null);
        wk.results.clear();
        tiles.reset();
        wk.page = 0;
        wk.emptyPages = 0;
        wk.total = 0;
    }

    function fetch(next) {
        const gen = ++wk.generation;
        feed.discard();
        wk.searching = true;
        wk.failure = "";
        if (next === 1)
            reset();
        if (!IslaSystem.available && IslaSystem.failed) {
            wk.searching = false;
            wk.failure = "helper";
            return;
        }
        IslaSystem.request("workshopSearch", {
            q: wk.query,
            sort: wk.sort,
            page: next
        }, (ok, result) => {
            if (gen !== wk.generation)
                return;
            if (!ok)
                return root.failed(String(result));
            if (!feed.hold(result))
                root.found(result);
        });
    }

    function failed(code) {
        wk.searching = false;
        wk.failure = code;
        if (code === "noKey") {
            wk.keyed = false;
            wk.needsKey();
        }
    }

    function found(result) {
        wk.searching = false;
        wk.keyed = result.keyed !== false;
        wk.page = result.page;
        wk.lastPage = result.lastPage;
        wk.total = result.total;
        const fresh = tiles.fresh(result.items, feed.queue.length, item => ({
                    item: item.id,
                    title: String(item.title),
                    thumb: "",
                    broken: item.preview !== true
                }));
        feed.add(fresh);
        // A page of only items already shown (Trending drifts between
        // pages) or filtered out adds no row, so the grid's end never
        // moves into view again: the next one is asked for here, at most
        // three in a row.
        wk.emptyPages = fresh.length > 0 ? 0 : wk.emptyPages + 1;
        if (fresh.length === 0 && wk.emptyPages <= 3)
            Qt.callLater(wk.loadMore);
    }
}
