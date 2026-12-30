// Spotify account and library: the signed-in profile, the browser's pages of rows, and saving to the library.
import QtQuick
import Quickshell
import "library/home.js" as Home
import "library/lists.js" as Lists
import "library/pages/album.js" as Album
import "library/pages/artist.js" as Artist
import "library/pages/playlist.js" as Playlist
import "library/pages/show.js" as Show
import "library/queue.js" as Queue
import "library/recent.js" as Recent
import "library/search.js" as Search

// load(kind, arg, cb) answers cb({ rows, next, error }), plus `empty: true`
// when a drill page holds only its hero and `missing: true` when Spotify
// says it is gone (404). Rows are built in rows.js. Paged kinds (playlists,
// albums, liked, playlist, album) answer their first page with `paged:
// true`, the item `total` and the `prefix` rows before the items; loadAt()
// fetches the page of 50 at an item offset. Kinds:
//   home       arg null. "Jump back in" cards (up to 5 recently played
//              contexts), "Your top songs this month" (4), "Your artists"
//              cards (5), "Your playlists" (4). A failed or empty section is
//              left out (403 on /me/top without user-top-read too); error
//              only when every request failed.
//   search     arg { query, type }, type all | track | artist | album |
//              playlist | show. All: sections Songs (4), Artists, Albums,
//              Playlists, Podcasts (3 each) from limit 5; one type: its rows
//              (limit 10), no header.
//   playlists  /me/playlists: header "Your playlists" with the count (it
//              holds the sort), then playlist rows.
//   albums     /me/albums: header "Your albums", then album rows with
//              `addedAt`.
//   artists    /me/following, every page followed at once: header "Artists
//              you follow", then artist rows (`complete: true`).
//   liked      /me/tracks: the Liked Songs hero, then songs (with
//              `addedAt`) playing in the collection context.
//   recent     recently played under day headers (Today, Yesterday, weekday),
//              meta "4 min ago", "2 h ago" or "22:14"; rows keep `context`.
//   queue      arg { contextUri }: "Playing now" and "Next from <context>"
//              (Enter skips to the song).
//   album      arg open: hero, then numbered tracks; paged.
//   playlist   arg open: hero, then its songs (paged) for playlists you own or
//              collaborate on, else a lock note.
//   artist     arg open: hero, "Your most played", "Albums", "Singles and EPs".
//   show       arg open: hero, then "Episodes".
//   resume     arg null: up to 3 recently played contexts as rows for the
//              player's idle card.
// `arg open` is a row's open target { kind, id, uri, title, image }.
Scope {
    id: library

    required property SpotifyApi api
    property bool ready: false

    // { id, name } of the signed-in account, or null.
    property var me: null

    // Context uri -> what cards and "Next from" show of it (contexts.js).
    property var contexts: ({})

    onMeChanged: contexts = ({})

    function fetchMe() {
        if (me || !ready)
            return;
        api.request("GET", "/me", {}, (status, body) => { // i18n: not text
            if (status === 200 && body)
                library.me = {
                    id: body.id,
                    name: body.display_name || body.id
                };
        });
    }

    // What the loaders in library/ work with.
    function env() {
        return {
            api: library.api,
            me: library.me,
            contexts: library.contexts
        };
    }

    function load(kind, arg, cb) {
        const loader = {
            home: Home.loadHome,
            resume: Home.loadResume,
            search: Search.loadSearch,
            playlists: Lists.loadPlaylists,
            albums: Lists.loadAlbums,
            artists: Lists.loadArtists,
            liked: Lists.loadLiked,
            recent: Recent.loadRecent,
            queue: Queue.loadQueue,
            album: Album.loadAlbum,
            playlist: Playlist.loadPlaylist,
            artist: Artist.loadArtist,
            show: Show.loadShow
        }[kind];
        // Drill kinds also take a bare id (the dev IPC's `page <kind> <id>`).
        if (loader)
            loader(env(), typeof arg === "string" ? {
                id: arg
            } : arg, cb);
    }

    // The page of a paged kind at item `offset`: cb({ rows, error }), the
    // items only, without the header or hero.
    function loadAt(kind, arg, offset, cb) {
        Lists.loadAt(env(), kind, typeof arg === "string" ? {
            id: arg
        } : arg, offset, cb);
    }

    // Saves (on) or removes an album, playlist, artist or show; cb(ok).
    function saveToLibrary(uri, on, cb) {
        api.request(on ? "PUT" : "DELETE", "/me/library", { // i18n: not text
            query: {
                uris: uri
            }
        }, status => {
            if (cb)
                cb(status >= 200 && status < 300);
        });
    }
}
