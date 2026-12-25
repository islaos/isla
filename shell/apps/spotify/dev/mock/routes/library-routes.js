// Mock Spotify library endpoints: my playlists, liked songs, saved albums, followed artists and the library save and remove.
.pragma library
.import "../catalog.js" as Catalog
.import "../objects/objects.js" as Objects
.import "../objects/playlist-objects.js" as Playlists
.import "../responses.js" as Responses
.import "../state/player-state.js" as State
.import "../state/large.js" as Large

// The large library when the store uses it (built on first use), else null.
function large() {
    return State.store.library === "large" ? Large.data() : null;
}

function gone(id) {
    return State.store.gonePlaylists.indexOf(id) >= 0;
}

function myPlaylists(method, query) {
    var big = large();
    var defs = (big ? Catalog.playlists.concat(big.playlistList) : Catalog.playlists).filter(function (p) {
        return !gone(p.id);
    });
    return (
        Responses.badLimit(query, 50) ||
        Responses.page(defs, query, "/me/playlists", function (p) {
            return Playlists.playlist(p, false);
        })
    );
}

// When a liked song was saved: this session, the catalog's date, the large library's.
function likedAt(id) {
    var big = Large.peek();
    return State.store.likedAt[id] || Catalog.likedAdded[id] || (big && big.likedAt[id]) || "2026-09-20T18:00:00Z";
}

function likedTracks(method, query) {
    return (
        Responses.badLimit(query, 50) ||
        Responses.page(State.store.likedList, query, "/me/tracks", function (id) {
            return { added_at: likedAt(id), track: Objects.item(id) };
        })
    );
}

// GET /me/albums: items { added_at, album }, newest first.
function savedAlbums(method, query) {
    var big = large();
    var list = big ? Catalog.savedAlbums.concat(big.saved) : Catalog.savedAlbums;
    return (
        Responses.badLimit(query, 50) ||
        Responses.page(list, query, "/me/albums", function (e) {
            return { added_at: e[1], album: Objects.album(e[0]) };
        })
    );
}

// GET /me/following?type=artist: cursor paged by the last item's id, in follow order.
function following(method, query) {
    if (query.type !== "artist") return Responses.error(400, "Invalid type");
    var bad = Responses.badLimit(query, 50);
    if (bad) return bad;
    var big = large();
    var ids = big ? Catalog.followed.concat(big.followed) : Catalog.followed;
    var limit = parseInt(query.limit || "20");
    var start = query.after ? ids.indexOf(query.after) + 1 : 0;
    var slice = ids.slice(start, start + limit);
    var url = "https://api.spotify.com/v1/me/following?type=artist";
    var after = start + limit < ids.length && slice.length ? slice[slice.length - 1] : null;
    return Responses.ok({
        artists: {
            href: url + (query.after ? "&after=" + query.after : "") + "&limit=" + limit,
            items: slice.map(Objects.artist),
            limit: limit,
            next: after ? url + "&after=" + after + "&limit=" + limit : null,
            cursors: { after: after },
            total: ids.length,
        },
    });
}

function isSaved(uri) {
    var id = Objects.idOf(uri);
    return id === State.store.track ? State.store.liked : State.store.likedList.indexOf(id) >= 0;
}

// GET /me/library/contains?uris=: one flag per uri.
function libraryContains(method, query) {
    return Responses.ok(
        String(query.uris || "")
            .split(",")
            .map(isSaved)
    );
}

// PUT saves the items in `uris` (dated now), DELETE removes them.
function libraryUpdate(method, query) {
    var s = State.store;
    String(query.uris || "")
        .split(",")
        .forEach(function (uri) {
            var id = Objects.idOf(uri);
            var at = s.likedList.indexOf(id);
            if (id === s.track) s.liked = method === "PUT";
            if (method === "PUT" && at < 0 && uri.indexOf(":track:") > 0) {
                s.likedList.unshift(id);
                s.likedAt[id] = new Date().toISOString().replace(/\.\d+Z$/, "Z");
            }
            if (method === "DELETE" && at >= 0) s.likedList.splice(at, 1);
        });
    return Responses.ok(null);
}
