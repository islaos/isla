// Mail's listed box: the view (box, category, search), its threads page by page, the cached first page while the fresh one loads, and its error.
import QtQuick

// show() starts a new list: the helper sends the cached first page as a
// part (`cached` then) and the fresh one as its reply. fetch(true) is a
// quiet refresh (a `changed` event): the rows stay until the fresh ones
// land, as many as were listed. Replies to an older list are dropped
// (`gen`). Rows in `hidden` (an archive in flight) never come back with
// a refresh.
QtObject {
    id: list

    required property var core
    required property var store
    property var hidden: ({})

    property var view: ({
            box: "inbox",
            category: "primary",
            query: ""
        })
    property var threads: []
    property bool loading: false
    property bool cached: false
    property bool more: false
    property string error: ""
    property string cursor: ""
    property int gen: 0

    function clear() {
        gen++;
        threads = [];
        loading = false;
        cached = false;
        more = false;
        error = "";
        cursor = "";
    }

    function show(box, category, query) {
        view = {
            box: box || "inbox",
            category: category || "",
            query: query || ""
        };
        fetch(false);
    }

    function args(limit, from) {
        return {
            account: store.account,
            box: view.box,
            category: view.category,
            query: view.query,
            limit: limit,
            cursor: from
        };
    }

    function visible(rows) {
        return rows.filter(t => !hidden[t.id]);
    }

    function fetch(quiet) {
        if (store.account === "")
            return clear();
        const g = ++gen;
        if (!quiet) {
            threads = [];
            error = "";
            more = false;
        }
        cached = false;
        loading = true;
        core.request("list", args(quiet ? Math.max(50, threads.length) : 50, ""), (ok, r) => {
            if (g !== gen)
                return;
            loading = false;
            cached = false;
            if (!ok) {
                error = r;
                return;
            }
            error = "";
            threads = visible(r.threads);
            cursor = r.cursor;
            more = r.more;
        }, part => {
            if (g !== gen || quiet || !part.cached)
                return;
            threads = visible(part.threads);
            cursor = part.cursor;
            more = part.more;
            cached = true;
        });
    }

    function loadMore() {
        if (!more || loading || cached || store.account === "")
            return;
        const g = gen;
        loading = true;
        core.request("list", args(50, cursor), (ok, r) => {
            if (g !== gen)
                return;
            loading = false;
            if (!ok)
                return store.toast(qsTrId("mail.mailList.couldntLoadMore"), null);
            const seen = {};
            for (const t of threads)
                seen[t.id] = true;
            threads = threads.concat(visible(r.threads).filter(t => !seen[t.id]));
            cursor = r.cursor;
            more = r.more;
        });
    }
}
