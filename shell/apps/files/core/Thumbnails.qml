// Thumbnail cache: asks the core for missing thumbnails in batches and bumps `revision` when they arrive.

import QtQuick
import Quickshell
import qs.services.core

// Thumbnails by size, path and mtime. `thumbFor` answers from the cache or queues
// the path; queued paths go to the core as one `thumbs` request per size
// every 30 ms, and arrivals bump `revision` (batched every 50 ms) so
// bindings that read it re-evaluate.
Scope {
    id: thumbnails

    required property CoreProcess core

    property int revision: 0
    property var thumbs: ({})
    property var thumbQueue: ({})

    // The thumbnail to show for `entry` ("" while there is none), asking
    // the core for it the first time.
    function thumbFor(entry, size) {
        if (!entry || !(entry.kind === "image" || entry.kind === "video" || entry.kind === "pdf"))
            return "";
        // Never hand an SVG to QtSvg in the shell: it parses untrusted input.
        // Only a thumbnail made by the core's jail may stand in for it.
        const wanted = size || "large";
        const key = keyOf(entry, wanted);
        const known = thumbs[key];
        if (known !== undefined)
            return known;
        if (entry.thumb && wanted === "large") {
            thumbs[key] = entry.thumb;
            return entry.thumb;
        }
        const slot = wanted + "|" + entry.path;
        if (!thumbQueue[slot]) {
            thumbQueue[slot] = {
                "key": key,
                "path": entry.path,
                "size": wanted
            };
            thumbBatch.restart();
        }
        return "";
    }

    function keyOf(entry, size) {
        return size + "|" + entry.path + "|" + entry.mtime;
    }

    // Whether `entry`'s `large` thumbnail is known: made, or failed for good
    // (thumbFor then answers "" for ever).
    function settled(entry) {
        return thumbs[keyOf(entry, "large")] !== undefined; // i18n: not text
    }

    // A `thumb` event: the core made the thumbnail of `message.path`, or
    // dropped the request (its queue was full): then nothing is settled,
    // and the bump lets a tile still showing that file ask again.
    function arrived(message) {
        const slot = message.size + "|" + message.path;
        const queued = thumbQueue[slot];
        delete thumbQueue[slot];
        if (queued && !message.dropped)
            thumbs[queued.key] = message.thumb;
        thumbBump.restart();
    }

    // The core went away with the requests in flight.
    function forgetQueued() {
        thumbQueue = {};
    }

    Timer {
        id: thumbBatch

        interval: 30
        onTriggered: {
            const bySize = {};
            for (const slot in thumbnails.thumbQueue) {
                const queued = thumbnails.thumbQueue[slot];
                if (queued.sent)
                    continue;
                queued.sent = true;
                (bySize[queued.size] = bySize[queued.size] || []).push(queued.path);
            }
            for (const size in bySize)
                thumbnails.core.request("thumbs", {
                    "paths": bySize[size],
                    "size": size
                });
        }
    }

    Timer {
        id: thumbBump

        interval: 50
        onTriggered: thumbnails.revision++
    }
}
