// A fresh mock store: the catalog's device list, liked songs and now playing, in the library size asked for.
.pragma library
.import "../catalog.js" as Catalog
.import "large.js" as Large

function copyDevices() {
    return Catalog.devices.map(function (d) {
        return Object.assign({}, d);
    });
}

function likedFor(mode) {
    return mode === "large" ? Catalog.liked.concat(Large.data().liked) : Catalog.liked.slice();
}

function make(libraryMode) {
    return {
        auth: "ready",
        authReason: "",
        premium: true,
        online: true,
        stateKnown: true,
        rateLimited: false,
        retryAfter: 30,
        errors: {},
        calls: {},
        hold: [],
        latency: 160,
        track: Catalog.now.track,
        isPlaying: true,
        positionMs: Catalog.now.progressMs,
        since: Date.now(),
        shuffle: false,
        repeat: "off",
        liked: false,
        context: Catalog.now.context,
        devices: copyDevices(),
        active: Catalog.now.device,
        volume: 62,
        queue: { next: Catalog.queueNext.slice(), sent: [], fromYou: Catalog.queuedByYou.slice() },
        history: [],
        library: libraryMode,
        likedList: likedFor(libraryMode),
        likedAt: {},
        gonePlaylists: [],
    };
}
