// Dev IPC for the Workshop (isladevworkshop): the subscribed items with why each cannot play, the libraries, and the Workshop page's search state, as JSON; asking for the next page and listing again.
import QtQuick
import Quickshell.Io
import qs.services.workshop

// For the sandbox's Workshop checks (docs/sandbox.md, "Steam Workshop"):
//   source()   {"loaded", "error", "steam", "installed", "libraries",
//              "watching", "items": [{id, title, type, playable, reason,
//              path}]}
//   browser()  {"query", "sort", "count", "page", "lastPage", "total",
//              "searching", "failure", "keyed"}
//   more()     the next page, as the grid's end coming into view asks
//   refresh()  WorkshopSource lists again
IpcHandler {
    target: "isladevworkshop"

    function source(): string {
        const s = WorkshopSource;
        return JSON.stringify({
            loaded: s.loaded,
            error: s.error,
            steam: s.steam,
            installed: s.installed,
            libraries: s.libraries,
            watching: s.watching,
            items: s.items.map(i => ({
                        id: i.id,
                        title: i.title,
                        type: i.type,
                        playable: i.playable,
                        reason: i.reason,
                        path: i.path
                    }))
        });
    }

    function browser(): string {
        const w = Workshop;
        return JSON.stringify({
            query: w.query,
            sort: w.sort,
            count: w.results.count,
            page: w.page,
            lastPage: w.lastPage,
            total: w.total,
            searching: w.searching,
            failure: w.failure,
            keyed: w.keyed
        });
    }

    function more(): void {
        Workshop.loadMore();
    }

    function refresh(): void {
        WorkshopSource.refresh();
    }
}
