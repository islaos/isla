// Which of the browser's cached pages a library write from Isla makes stale: saves, removals and playlist item changes.
.pragma library

// The page keys (PageStack's cache keys) a successful `method` on `path`
// with `query` changes, or [] for anything that is not a library write.
// PUT and DELETE /me/library name their items in `uris`: a song or an
// episode changes Liked Songs, an album Your albums, an artist Artists you
// follow, a playlist Your playlists, and each item's own drill page (its
// saved flag). Any change to /playlists/{id}/items changes that playlist.
// Home reads the same lists, so it goes too.
function staleKeys(method, path, query) {
    if (method === "GET")
        return [];
    if (path === "/me/library") {
        const keys = ["home"];
        const lists = { track: "liked", episode: "liked", album: "albums", artist: "artists", playlist: "playlists" };
        for (const uri of String((query && query.uris) || "").split(",")) {
            const parts = uri.split(":");
            const kind = parts[1] || "";
            if (lists[kind] && keys.indexOf(lists[kind]) < 0)
                keys.push(lists[kind]);
            if (["album", "artist", "playlist", "show"].indexOf(kind) >= 0)
                keys.push(kind + ":" + parts[2]);
        }
        return keys;
    }
    const items = /^\/playlists\/([^/]+)\/items$/.exec(path);
    return items ? ["home", "playlists", "playlist:" + items[1]] : [];
}
