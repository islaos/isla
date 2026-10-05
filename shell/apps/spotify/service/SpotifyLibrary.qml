// Spotify account and library: the signed-in profile, and pages of rows for search, library lists and drill-ins.
import QtQuick
import Quickshell
import "rows.js" as Rows

Scope {
    id: library

    required property SpotifyApi api
    property bool ready: false

    // { id, name } of the signed-in account, or null.
    property var me: null

    function fetchMe() {
        if (me || !ready)
            return;
        api.request("GET", "/me", {}, (status, body) => {
            if (status === 200 && body)
                library.me = { id: body.id, name: body.display_name || body.id };
        });
    }

    // The request and row mapper for one load of `kind`; `paged` kinds
    // follow `next` URLs through loadMore().
    function source(kind, arg) {
        return {
            search: { path: "/search", query: { q: arg, type: "track,artist,album,playlist", limit: 5 }, rows: body => Rows.searchRows(body, library.me) },
            recent: { path: "/me/player/recently-played", query: { limit: 30 }, rows: Rows.recentRows },
            queue: { path: "/me/player/queue", query: {}, rows: Rows.queueRows },
            devices: { path: "/me/player/devices", query: {}, rows: Rows.deviceRows },
            playlists: { paged: true, path: "/me/playlists", query: { limit: 50 } },
            liked: { paged: true, path: "/me/tracks", query: { limit: 50 } },
            playlist: { paged: true, path: "/playlists/" + (arg && arg.id) + "/items", query: { limit: 50, additional_types: "episode" } },
            album: { paged: true, path: "/albums/" + (arg && arg.id) + "/tracks", query: { limit: 50 } },
            artist: { paged: true, path: "/artists/" + (arg && arg.id) + "/albums", query: { limit: 20, include_groups: "album,single" } }
        }[kind];
    }

    // Loads a page of rows. kind: recent | search | playlists | liked |
    // queue | devices | playlist | album | artist. cb({ rows, next, error }).
    function load(kind, arg, cb) {
        const src = source(kind, arg);
        if (!src)
            return;
        if (src.paged) {
            pageOf(src.path, src.query, Rows.pageMapper(kind, arg, () => library.me), cb);
            return;
        }
        api.request("GET", src.path, { query: src.query }, (status, body, err) => {
            if (status !== 200)
                return cb({ rows: [], next: "", error: err || library.api.errorText(status, body) });
            cb({ rows: src.rows(body), next: "", error: "" });
        });
    }

    // Follows a page's `next` URL; same callback shape as load().
    function loadMore(kind, arg, url, cb) {
        const mapper = Rows.pageMapper(kind, arg, () => library.me);
        if (mapper)
            pageOf(url, {}, mapper, cb);
    }

    function pageOf(path, query, toRows, cb) {
        api.request("GET", path, { query: query }, (status, body, err) => {
            if (status !== 200)
                return cb({ rows: [], next: "", error: err });
            cb({ rows: toRows(body), next: body.next || "", error: "" });
        });
    }
}
