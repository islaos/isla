// Mock Spotify playback: scenario, devices, the play cursor and its commands.
.pragma library
.import "catalog.js" as Catalog
.import "responses.js" as Responses

var scenario = "playing";

var devices = [
    { id: "dev-island", name: "Isla", type: "Computer", is_active: true, is_restricted: false, supports_volume: true, volume_percent: 62 },
    { id: "dev-phone", name: "Pixel 8", type: "Smartphone", is_active: false, is_restricted: false, supports_volume: true, volume_percent: 40 },
    { id: "dev-speaker", name: "Living room", type: "Speaker", is_active: false, is_restricted: false, supports_volume: true, volume_percent: 25 }
];

// Playback: a list of track ids and a cursor, like a context being played.
var player = {
    list: Catalog.albumTracks("currents").map(function (t) { return t.id; }),
    index: 0,
    context: { type: "album", uri: "spotify:album:currents" },
    queued: [],
    playing: true,
    positionMs: 74000,
    since: Date.now(),
    shuffle: false,
    repeat: "off"
};

function setScenario(name) {
    scenario = name;
    var activeDevice = name === "playing" || name === "paused" || name === "premium";
    devices.forEach(function (d) { d.is_active = activeDevice && d.id === "dev-island"; });
    player.playing = name === "playing";
    player.positionMs = 74000;
    player.since = Date.now();
}

function scenarioIs(name) {
    return scenario === name;
}

function position() {
    var p = player.positionMs + (player.playing ? Date.now() - player.since : 0);
    var t = currentTrack();
    if (t && p >= t.duration_ms) {
        advance(1);
        return position();
    }
    return p;
}

function freeze() {
    player.positionMs = position();
    player.since = Date.now();
}

function currentTrack() {
    return Catalog.trackById(player.list[player.index]);
}

function advance(dir) {
    if (dir > 0 && player.queued.length > 0)
        player.list.splice(player.index + 1, 0, player.queued.shift());
    player.index = player.index + dir;
    if (player.index >= player.list.length)
        player.index = player.repeat === "off" ? player.list.length - 1 : 0;
    if (player.index < 0)
        player.index = 0;
    player.positionMs = 0;
    player.since = Date.now();
}

function activeDevice() {
    for (var i = 0; i < devices.length; i++)
        if (devices[i].is_active)
            return devices[i];
    return null;
}

function deviceById(id) {
    return devices.filter(function (d) { return d.id === id; })[0];
}

function activate(device) {
    devices.forEach(function (d) { d.is_active = d === device; });
}

// The device a command targets: `deviceId` (made active) or the active one.
function commandDevice(deviceId) {
    if (!deviceId)
        return activeDevice();
    var device = deviceById(deviceId) || null;
    if (device)
        activate(device);
    return device;
}

// GET /me/player: 204 while no device is active.
function snapshot() {
    var d = activeDevice();
    if (!d)
        return Responses.noContent();
    var t = currentTrack();
    return Responses.ok({
        device: d, shuffle_state: player.shuffle, repeat_state: player.repeat, timestamp: Date.now(),
        context: player.context, progress_ms: position(), is_playing: player.playing,
        item: t, currently_playing_type: "track" });
}

function queueView() {
    var cur = activeDevice() ? currentTrack() : null;
    var upcoming = player.queued.map(Catalog.trackById).concat(player.list.slice(player.index + 1).map(Catalog.trackById));
    return Responses.ok({ currently_playing: cur, queue: activeDevice() ? upcoming.slice(0, 20) : [] });
}

// PUT /me/player: moves playback to `body.device_ids[0]`.
function transfer(body) {
    var target = deviceById(body.device_ids[0]);
    if (!target)
        return Responses.error(404, "Device not found");
    activate(target);
    if (body.play)
        player.playing = true;
    player.since = Date.now();
    return Responses.noContent();
}

function contextTracks(kind, id) {
    switch (kind) {
    case "album":
        return Catalog.albumTracks(id);
    case "playlist":
        return (Catalog.playlistById(id) || { tracks: [] }).tracks;
    case "artist":
        return Catalog.tracks.filter(function (t) { return t.artists[0].id === id; });
    case "collection":
        return Catalog.liked;
    default:
        return [];
    }
}

// Loads a context uri into the cursor; an error reply if it has no tracks.
function loadContext(uri) {
    var parts = uri.split(":");
    var kind = parts[1] === "user" ? "collection" : parts[1];
    var list = contextTracks(kind, parts[parts.length - 1]);
    if (list.length === 0)
        return Responses.error(404, "Context not found");
    player.list = list.map(function (t) { return t.id; });
    player.context = { type: kind, uri: uri };
    return null;
}

// Puts the cursor where the play request's `offset` and `position_ms` say.
function seekStart(body) {
    player.index = 0;
    if (body.offset && body.offset.position !== undefined)
        player.index = body.offset.position;
    if (body.offset && body.offset.uri) {
        var at = player.list.indexOf(body.offset.uri.split(":").pop());
        player.index = Math.max(0, at);
    }
    player.positionMs = body.position_ms || 0;
}

// Starts playback the way PUT /me/player/play does: a context with an
// optional offset, or a list of uris.
function play(body) {
    body = body || {};
    if (body.context_uri) {
        var failed = loadContext(body.context_uri);
        if (failed)
            return failed;
    } else if (body.uris) {
        player.list = body.uris.map(function (u) { return u.split(":").pop(); });
        player.context = null;
    }
    if (body.context_uri || body.uris)
        seekStart(body);
    player.playing = true;
    player.since = Date.now();
    return Responses.noContent();
}

// The other /me/player/<name> commands, run on a frozen position.
var commands = {
    pause: function () { player.playing = false; },
    next: function () { advance(1); },
    previous: function () { advance(position() > 3000 ? 0 : -1); },
    seek: function (query) { player.positionMs = parseInt(query.position_ms); },
    volume: function (query, device) { device.volume_percent = parseInt(query.volume_percent); },
    shuffle: function (query) { player.shuffle = query.state === "true"; },
    repeat: function (query) { player.repeat = query.state; },
    queue: function (query) { player.queued.push(query.uri.split(":").pop()); }
};
