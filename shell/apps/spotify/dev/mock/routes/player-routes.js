// Mock Spotify /me/player/* endpoints: state reads, devices, queue, recently played, transfer and commands.
.pragma library
.import "../catalog.js" as Catalog
.import "../objects/objects.js" as Objects
.import "../objects/playlist-objects.js" as Playlists
.import "../responses.js" as Responses
.import "../state/player-state.js" as State
.import "../player-commands.js" as Commands

function contextObj(uri) {
    if (!uri) return null;
    var parts = uri.split(":");
    var type = parts[1] === "user" ? "collection" : parts[1];
    var id = parts[parts.length - 1];
    var l =
        type === "collection"
            ? {
                  href: "https://api.spotify.com/v1/me/tracks",
                  external_urls: { spotify: "https://open.spotify.com/collection/tracks" },
              }
            : Objects.link(type, id);
    return { type: type, uri: uri, href: l.href, external_urls: l.external_urls };
}

function devicesView() {
    var s = State.store;
    return s.devices.map(function (d) {
        return Playlists.device(d, s.active, s.volume);
    });
}

// GET /me/player: 204 while no device is active or nothing is loaded. An
// episode is only returned with additional_types=episode, as live.
function snapshot(query) {
    var s = State.store;
    var d = State.activeDevice();
    if (!d || !s.track) return Responses.noContent();
    var item = Objects.item(s.track);
    var episode = item && item.type === "episode";
    var wantsEpisodes = String(query.additional_types || "").indexOf("episode") >= 0;
    return Responses.ok({
        device: Playlists.device(d, s.active, s.volume),
        shuffle_state: s.shuffle,
        smart_shuffle: false,
        repeat_state: s.repeat,
        timestamp: Date.now(),
        context: contextObj(s.context),
        progress_ms: Math.round(State.position()),
        is_playing: s.isPlaying,
        item: episode && !wantsEpisodes ? null : item,
        currently_playing_type: episode ? "episode" : "track",
        actions: { disallows: {} },
    });
}

// GET /me/player/queue: what Isla sent first, then Spotify's next items.
function queueView() {
    var s = State.store;
    var on = State.activeDevice() && s.track;
    var ids = on ? s.queue.sent.concat(s.queue.next) : [];
    return Responses.ok({
        currently_playing: on ? Objects.item(s.track) : null,
        queue: ids.slice(0, 20).map(Objects.item),
    });
}

// played_at for "minutes ago", or yesterday at 22:14 local time.
function playedAt(when) {
    if (when !== "yesterday") return new Date(Date.now() - when * 60000).toISOString();
    var d = new Date();
    d.setDate(d.getDate() - 1);
    d.setHours(22, 14, 0, 0);
    return d.toISOString();
}

// GET /me/player/recently-played: cursor-paged (before/after), newest first.
function recentlyPlayed(query) {
    var limit = parseInt(query.limit || "20");
    if (limit > 50) return Responses.error(400, "Invalid limit");
    var items = Catalog.recent.slice(0, limit).map(function (r) {
        return { track: Objects.item(r[0]), played_at: playedAt(r[1]), context: contextObj(r[2]) };
    });
    return Responses.ok({
        href: "https://api.spotify.com/v1/me/player/recently-played?limit=" + limit,
        items: items,
        limit: limit,
        next: null,
        cursors: { after: String(Date.now()), before: String(Date.now() - 86400000) },
    });
}

// Reads that never need a device, or null when the request is a command.
function read(method, path, query, body) {
    if (path === "/me/player/devices") return Responses.ok({ devices: devicesView() });
    if (path === "/me/player" && method === "PUT") return Commands.transfer(body);
    if (path === "/me/player" || path === "/me/player/currently-playing") return snapshot(query);
    if (path === "/me/player/queue" && method === "GET") return queueView();
    if (path === "/me/player/recently-played") return recentlyPlayed(query);
    return null;
}

// Every path starting with /me/player.
function handle(method, path, query, body) {
    if (method !== "GET" && !State.store.premium)
        return Responses.error(403, "Player command failed: Premium required", "PREMIUM_REQUIRED");
    var r = read(method, path, query, body);
    if (r) return r;
    var name = path.indexOf("/me/player/") === 0 ? path.slice("/me/player/".length) : "";
    return Commands.run(name, query, body);
}
