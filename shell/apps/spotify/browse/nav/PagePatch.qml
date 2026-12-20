// Patches a like or a save into a list sorted A to Z, reloading it whole at most once per session.
import QtQuick
import qs.apps.spotify
import "paging.js" as Paging

QtObject {
    id: writes

    required property QtObject pages
    // The lists a like already reloaded in full this session (by page key).
    property var _reloaded: ({})

    // A like or a save from Isla on a list sorted A to Z: the newest 50 come
    // again and the write's songs join or leave. The count must match
    // Spotify's total less the items it never sends (`gap`); one that still
    // disagrees reloads the whole list, at most once per list a session,
    // after which the new gap is taken as it is.
    function patch(p, write) {
        const gen = p.gen;
        Spotify.loadAt(p.kind, p.arg, 0, res => {
            if (p.gen !== gen || !p.natural)
                return;
            const next = res.error ? null : Paging.merged(p.natural, p.prefix, res.rows, write);
            const items = next ? next.length - p.prefix : -1;
            if (!next || items !== res.total - (p.gap || 0) && !writes._reloaded[p.key]) {
                writes._reloaded[p.key] = true;
                return writes.pages.load(p, true);
            }
            p.total = res.total;
            p.gap = res.total - items;
            p.natural = Paging.recounted(next, p.prefix, res.total);
            p.rows = Paging.byName(p.natural, p.prefix);
            writes.pages.store(p);
            writes.pages.touch(p);
        });
    }
}
