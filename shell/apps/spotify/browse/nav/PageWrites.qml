// Library writes against the browser's pages: drops the cached pages a like, a save or a playlist change touches.
import QtQuick
import qs.apps.spotify

QtObject {
    id: writes

    required property PageStack pages

    // Isla's own library writes (a like, a save, a playlist change) drop
    // the cached pages they change at once, so Liked shows a song just
    // liked. A list sorted A to Z gets the write patched in (one request);
    // the page on screen reloads; the pages under it reload when they show
    // again. Changes made elsewhere (the phone) wait out the cache.
    function forget(write) {
        for (const key of write.keys)
            delete pages.cache[key];
        for (const p of pages.stack) {
            if (write.keys.indexOf(p.key) < 0)
                continue;
            if (p.natural && p.progress < 0)
                pages.fill.patch(p, write);
            else if (p === pages.page && !p.loading)
                pages.load(p, true);
            else
                p.stale = true;
        }
    }

    readonly property Connections _writes: Connections {
        target: Spotify

        function onLibraryWriteChanged() {
            writes.forget(Spotify.libraryWrite);
        }
    }
}
