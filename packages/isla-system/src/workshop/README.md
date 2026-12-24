# Steam Workshop

Wallpaper Engine's Steam Workshop: searches, previews and the items Steam downloaded.

Searches use the Steam Web API with the user's key, kept in the keyring. Requests go through `curl`, with the URL on its stdin and never in its arguments, since the URL carries the key. Previews are untrusted: they are checked before they enter the cache. The downloaded items are read from the Steam libraries on disk, watched only while the island shows the Workshop.

- Requests and rules: [`PROTOCOL.md`](../../PROTOCOL.md), "Workshop"
- The page: [`shell/workshop`](../../../../shell/workshop)

<!-- pages:start -->

## Small folders

- `image/`: A preview's checks: the magic bytes (JPEG, PNG, GIF, WEBP) and the dimensions in its header (PNG IHDR, GIF screen, JPEG SOFn, WEBP VP8, VP8L, VP8X), read from untrusted bytes without ever panicking.
- `library/`: `workshopLibrary`: the Steam libraries libraryfolders.vdf lists, their state, and every downloaded Wallpaper Engine item with whether it is a playable video (at most 2000), in the order the picker shows them; and what to watch so the listing is taken again only when it may change.
- `search/`: One `workshopSearch` on its own thread: the key lookup, the QueryFiles call, the items that pass the filter, and the preview map the thumbs read.
- `watch/`: `workshopWatch`: while the island shows the Workshop, inotify on the libraries' watch set (library::targets: each folder with the names in it that count) and, when a library holds Wallpaper Engine, POLLPRI on proc/self/mountinfo.

## Files

- `handle.rs`: The `workshop*` commands: the dispatch and each command's handler.
- `mod.rs`: Wallpaper Engine's Steam Workshop: searches through the Steam Web API with the user's key (in the keyring), previews into a cache, and the items Steam already downloaded.
- `net.rs`: The Workshop's transfers: every URL (the key inside the API's) on curl's stdin config, never argv; only the API host or a Steam CDN host; HTTP statuses as error codes.
- `params.rs`: `workshopSearch`'s arguments and the QueryFiles URL they make: Wallpaper Engine's videos rated Everyone, the other types and ratings excluded.
- `text.rs`: Text from Steam and from project.json made safe to show: control and bidi characters dropped, trimmed, cut to a number of characters.
- `thumbs.rs`: The Workshop's previews on the shared queue and cache: `<id>.part` fetched from the search's preview URL, checked (status, type, size, magic, at most 2048x2048), renamed to `<id>.<ext>`.
- `url.rs`: The Workshop's URL rules: the only API host the key may go to, and the CDN rule a preview URL must pass before curl ever sees it.

<!-- pages:end -->
