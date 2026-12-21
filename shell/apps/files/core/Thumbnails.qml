// Thumbnail cache: asks the core for missing thumbnails in batches and bumps `revision` when they arrive.

import QtQuick
import Quickshell
import qs.services.core

// Thumbnails by path and mtime. `thumbFor` answers from the cache or queues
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
        const key = entry.path + "|" + entry.mtime;
        const known = thumbs[key];
        if (known !== undefined)
            return known;
        if (entry.thumb && size !== "x-large") {
            thumbs[key] = entry.thumb;
            return entry.thumb;
        }
        if (!thumbQueue[entry.path]) {
            thumbQueue[entry.path] = {
                "key": key,
                "size": size || "large"
            };
            thumbBatch.restart();
        }
        return "";
    }

    // Whether `entry`'s thumbnail is known: made, or failed for good
    // (thumbFor then answers "" for ever).
    function settled(entry) {
        return thumbs[entry.path + "|" + entry.mtime] !== undefined;
    }

    // A `thumb` event: the core made the thumbnail of `message.path`, or
    // dropped the request (its queue was full): then nothing is settled,
    // and the bump lets a tile still showing that file ask again.
    function arrived(message) {
        const queued = thumbQueue[message.path];
        const key = queued ? queued.key : message.path;
        delete thumbQueue[message.path];
        if (!message.dropped)
            thumbs[key] = message.thumb;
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
            for (const path in thumbnails.thumbQueue) {
                const queued = thumbnails.thumbQueue[path];
                if (queued.sent)
                    continue;
                queued.sent = true;
                (bySize[queued.size] = bySize[queued.size] || []).push(path);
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
