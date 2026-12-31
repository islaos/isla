// Looks up the first track of Spotify's queue ahead of time, so the next song's lyrics are cached.
import QtQuick
import Quickshell
import "../format.js" as Format
import "lyrics-record.js" as Rec

Scope {
    id: root

    property bool active: false
    required property var api
    required property var cache
    required property var client

    function run(playingId) {
        if (!active)
            return;
        api.request("GET", "/me/player/queue", {}, (status, body) => { // i18n: not text
            const item = status === 200 && body && body.queue ? body.queue[0] : null;
            const next = item ? Format.normalizeItem(item) : null;
            const id = Rec.idOf(next);
            if (id === "" || id === playingId || root.cache.read(id))
                return;
            root.client.lookup(next, false, result => {
                if (result.kind !== "offline")
                    root.cache.write(id, {
                        kind: result.kind,
                        record: result.record,
                        fetchedAt: Date.now(),
                        offsetMs: 0
                    });
            });
        });
    }
}
