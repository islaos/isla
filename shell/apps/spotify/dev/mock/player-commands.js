// Mock Spotify player commands: play a context or uris, transfer, and the /me/player/<name> commands on the store.
.pragma library
.import "catalog.js" as Catalog
.import "objects/objects.js" as Objects
.import "objects/playlist-objects.js" as Playlists
.import "responses.js" as Responses
.import "state/player-state.js" as State

// The item ids a context uri plays, in order.
function contextItems(uri) {
    var parts = String(uri).split(":");
    var kind = parts[1] === "user" ? "collection" : parts[1];
    var id = parts[parts.length - 1];
    if (kind === "album") {
        var def = Objects.albumDef(id);
        return def
            ? def.tracks.map(function (t, i) {
                  return id + "-" + (i + 1);
              })
            : [];
    }
    if (kind === "playlist") return (Playlists.playlistDef(id) || { tracks: [] }).tracks.slice();
    if (kind === "artist")
        return Objects.allTracks()
            .filter(function (t) {
                return t.artists[0].id === id;
            })
            .map(function (t) {
                return t.id;
            });
    if (kind === "collection") return State.store.likedList.slice();
    if (kind === "show")
        return Catalog.episodes.map(function (e) {
            return e.id;
        });
    return [];
}

// Where in `list` the play request's `offset` points.
function offsetIndex(list, offset) {
    if (!offset) return 0;
    if (offset.uri) return Math.max(0, list.indexOf(Objects.idOf(offset.uri)));
    return Math.min(Math.max(0, offset.position || 0), Math.max(0, list.length - 1));
}

// PUT /me/player/play: a context with an optional offset, a list of uris,
// or a resume. Spotify's next items become the rest of the list.
function play(body) {
    body = body || {};
    var s = State.store;
    var list = body.context_uri ? contextItems(body.context_uri) : body.uris ? body.uris.map(Objects.idOf) : null;
    if (list) {
        if (list.length === 0) return Responses.error(404, "Context not found");
        var at = offsetIndex(list, body.offset);
        State.load(list[at]);
        s.context = body.context_uri || null;
        s.queue.next = list.slice(at + 1);
        State.seekTo(body.position_ms || 0);
    }
    s.isPlaying = !!s.track;
    s.since = Date.now();
    return Responses.noContent();
}

// PUT /me/player: moves playback to `body.device_ids[0]`.
function transfer(body) {
    var target = State.deviceById(((body && body.device_ids) || [])[0]);
    if (!target) return Responses.error(404, "Device not found");
    if (target.restricted) return Responses.error(403, "Player command failed: Restriction violated", "UNKNOWN");
    State.freeze();
    State.activate(target);
    if (body.play) State.store.isPlaying = true;
    return Responses.noContent();
}

// Previous: back to the start after 3 s, else the track before (or the start).
function previous() {
    var s = State.store;
    if (State.position() > 3000 || s.history.length === 0) {
        State.seekTo(0);
        return;
    }
    if (s.track) s.queue.next.unshift(s.track);
    s.track = s.history.pop();
    s.liked = s.likedList.indexOf(s.track) >= 0;
    State.seekTo(0);
}

function volume(query, device) {
    if (device.supportsVolume === false)
        return Responses.error(403, "Player command failed: Cannot control device volume", "VOLUME_CONTROL_DISALLOW");
    var v = Math.max(0, Math.min(100, parseInt(query.volume_percent)));
    device.volume = v;
    State.store.volume = v;
    return null;
}

// The other /me/player/<name> commands, run on a frozen position; a reply
// replaces the default 204.
var commands = {
    pause: function () {
        State.store.isPlaying = false;
    },
    next: function () {
        State.advance();
    },
    previous: previous,
    seek: function (query) {
        var d = State.durationOf(State.store.track);
        State.seekTo(Math.min(parseInt(query.position_ms), Math.max(0, d - 500)));
    },
    volume: volume,
    shuffle: function (query) {
        State.store.shuffle = query.state === "true";
    },
    repeat: function (query) {
        State.store.repeat = query.state;
    },
    queue: function (query) {
        if (!Objects.item(Objects.idOf(query.uri))) return Responses.error(400, "Invalid track uri");
        State.store.queue.sent.push(Objects.idOf(query.uri));
        return null;
    },
};

// A command on the target device: `device_id` (made active) or the active one.
function run(name, query, body) {
    var device = query.device_id ? State.deviceById(query.device_id) : State.activeDevice();
    if (!device) return Responses.error(404, "Player command failed: No active device found", "NO_ACTIVE_DEVICE");
    if (device.restricted) return Responses.error(403, "Player command failed: Restriction violated", "UNKNOWN");
    if (query.device_id) State.activate(device);
    if (name === "play") return play(body);
    if (!Object.prototype.hasOwnProperty.call(commands, name)) return Responses.error(404, "Service not found");
    State.freeze();
    return commands[name](query, device) || Responses.noContent();
}
