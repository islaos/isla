// Mock Spotify account and playback store: the design mock's store.js fields, scenarios, the library size and the play clock.
.pragma library
.import "catalog.js" as Catalog
.import "objects.js" as Objects
.import "large.js" as Large

// One store, like the design mock's Store: account and network flags, the
// playback cursor and the device list. Routes read it; set() and
// setScenario() (dev IPC `spotifydev set|scenario`) change it.
//
//   auth           unconfigured | signedOut | authorizing | ready (the IPC mirrors it to Spotify.mockAuth)
//   authReason     "" | "expired": every request answers 401 invalid_grant
//   premium        false: player commands answer 403 PREMIUM_REQUIRED
//   online         false: every request fails with status 0
//   stateKnown     false: GET /me/player never answers
//   rateLimited    true: every request answers 429 with Retry-After `retryAfter`
//   errors         { "<path prefix>": status }: matching GETs answer that status (429 with Retry-After)
//   calls          { path: count }: library requests made (the player's polls not counted)
//   hold           ["<path prefix>" | "*"]: matching GETs never answer
//   latency        ms a GET takes (the IPC mirrors it to Spotify.mockLatency)
//   track, isPlaying, progressMs, shuffle, repeat, liked, context
//   devices, active (device id or ""), volume
//   queue          { next: [ids] Spotify's next items, sent: [ids] POSTed by Isla, fromYou: [ids] Isla's list }
//   library        "default" | "large" (large.js; ISLA_SPOTIFY_MOCK_LIBRARY sets it for every fresh store)
//   likedList      liked track ids, newest first;  likedAt   { id: added_at } of songs liked this session
//   gonePlaylists  [playlist ids]: /playlists/{id} and its items answer 404, /me/playlists drops them

// The library every fresh store starts with (setLibrary, from the env).
var libraryMode = "default";

var store = defaults();

function copyDevices() {
    return Catalog.devices.map(function (d) { return Object.assign({}, d); });
}

function likedFor(mode) {
    return mode === "large" ? Catalog.liked.concat(Large.data().liked) : Catalog.liked.slice();
}

function defaults() {
    return {
        auth: "ready", authReason: "", premium: true, online: true, stateKnown: true,
        rateLimited: false, retryAfter: 30, errors: {}, calls: {}, hold: [], latency: 160,
        track: Catalog.now.track, isPlaying: true, positionMs: Catalog.now.progressMs, since: Date.now(),
        shuffle: false, repeat: "off", liked: false, context: Catalog.now.context,
        devices: copyDevices(), active: Catalog.now.device, volume: 62,
        queue: { next: Catalog.queueNext.slice(), sent: [], fromYou: Catalog.queuedByYou.slice() },
        history: [], library: libraryMode, likedList: likedFor(libraryMode), likedAt: {}, gonePlaylists: []
    };
}

function reset() {
    store = defaults();
}

function durationOf(id) {
    var it = id ? Objects.item(id) : null;
    return it ? it.duration_ms : 0;
}

function position() {
    var p = store.positionMs + (store.isPlaying && store.track ? Date.now() - store.since : 0);
    var d = durationOf(store.track);
    if (store.track && p >= d) {
        advance();
        return position();
    }
    return p;
}

function freeze() {
    store.positionMs = position();
    store.since = Date.now();
}

function seekTo(ms) {
    store.positionMs = Math.max(0, ms);
    store.since = Date.now();
}

// Moves to `id` (or nothing), remembering the current one for previous.
function load(id) {
    if (store.track)
        store.history.push(store.track);
    store.track = id || null;
    store.liked = !!id && store.likedList.indexOf(id) >= 0;
    seekTo(0);
}

// Next: what Isla sent with POST /me/player/queue first, then Spotify's
// next items; the end of the queue stops playback at 0.
function advance() {
    var id = store.queue.sent.shift() || store.queue.next.shift();
    if (!id) {
        store.isPlaying = false;
        seekTo(0);
        return;
    }
    load(id);
}

function activeDevice() {
    for (var i = 0; i < store.devices.length; i++)
        if (store.devices[i].id === store.active)
            return store.devices[i];
    return null;
}

function deviceById(id) {
    return store.devices.filter(function (d) { return d.id === id; })[0] || null;
}

function activate(device) {
    store.active = device ? device.id : "";
    if (device && device.supportsVolume !== false)
        store.volume = device.volume;
}

var setters = {
    // Like the design mock's Store.reset: the liked flag only changes when given.
    track: function (v) { store.track = v || null; seekTo(0); },
    progressMs: function (v) { seekTo(v); },
    context: function (v) { store.context = v && typeof v === "object" ? v.uri : v || null; },
    isPlaying: function (v) { freeze(); store.isPlaying = !!v; },
    // The design mock's device shape works too: `active: true` marks the active one.
    devices: function (v) {
        store.devices = v.map(function (d) { return Object.assign({ volume: 50, supportsVolume: true, restricted: false }, d); });
        var on = store.devices.filter(function (d) { return d.active === true; })[0];
        activate(on || deviceById(store.active));
    },
    active: function (v) { activate(deviceById(v)); },
    // A library switch restarts the liked list (a likedList in the same patch still wins).
    library: function (v) { store.library = v === "large" ? "large" : "default"; store.likedList = likedFor(store.library); },
    volume: function (v) { store.volume = v; var d = activeDevice(); if (d) d.volume = v; },
    queue: function (v) {
        if (v.next)
            store.queue.next = v.next.slice();
        if (v.fromYou)
            store.queue.fromYou = v.fromYou.slice();
        if (v.sent)
            store.queue.sent = v.sent.slice();
    }
};

// Fields applied first, in this order: the library before its liked list,
// devices before the active one, the track before its position, the active
// device before an explicit volume.
var first = ["library", "devices", "track", "active", "volume"];

function rank(key) {
    var i = first.indexOf(key);
    return i < 0 ? first.length : i;
}

// Merges `patch` into the store; track, position and devices keep the clock and the device list consistent.
function set(patch) {
    freeze();
    Object.keys(patch).sort(function (a, b) { return rank(a) - rank(b); }).forEach(function (k) {
        if (setters[k])
            setters[k](patch[k]);
        else
            store[k] = patch[k];
    });
}

// The library every fresh store starts with (dev IPC, from ISLA_SPOTIFY_MOCK_LIBRARY); switches the live store too.
function setLibrary(mode) {
    var m = mode === "large" ? "large" : "default";
    if (m === libraryMode)
        return;
    libraryMode = m;
    set({ library: m });
}

// Named situations, each from a fresh store (the old names keep working).
var scenarios = {
    playing: {},
    paused: { isPlaying: false },
    idle: { active: "" },
    noDevice: { devices: [], active: "" },
    premium: { premium: false },
    nothing: { track: null, isPlaying: false, progressMs: 0 },
    episode: { track: "varanda-112", progressMs: 1234000, context: "spotify:show:varanda" },
    connecting: { stateKnown: false },
    offline: { online: false },
    rateLimited: { rateLimited: true },
    expired: { authReason: "expired", auth: "signedOut" },
    remote: { active: "phone" }
};

// A scenario name, or a JSON object of store fields merged into the current store.
function setScenario(name) {
    var text = String(name || "").trim();
    if (text.charAt(0) === "{") {
        set(JSON.parse(text));
        return;
    }
    reset();
    if (scenarios[text])
        set(scenarios[text]);
}

// The store as JSON for the dev IPC (position resolved now).
function dump() {
    var s = Object.assign({}, store, { progressMs: Math.round(position()) });
    delete s.positionMs;
    delete s.since;
    return s;
}
