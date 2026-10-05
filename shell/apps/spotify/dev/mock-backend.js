// In-memory stand-in for api.spotify.com, used when ISLA_SPOTIFY_MOCK=1.
.pragma library

// An in-memory stand-in for api.spotify.com, used when ISLA_SPOTIFY_MOCK=1
// or by the dev harness. It answers the same paths with the same JSON shapes
// (post February 2026: playlist `items`, search limit capped at 10), so the
// service's normalizers and the views run exactly as they would live.
//
// `scenario` picks the account situation:
//   playing    a device is active and music plays
//   paused     same, paused
//   idle       devices exist but nothing is active (GET /me/player is 204)
//   noDevice   no device at all; play answers 404 NO_ACTIVE_DEVICE
//   premium    player commands answer 403 PREMIUM_REQUIRED

var scenario = "playing";

function ms(m, s) {
    return (m * 60 + s) * 1000;
}

var artists = {
    daft: { id: "daft", name: "Daft Punk" },
    tame: { id: "tame", name: "Tame Impala" },
    radio: { id: "radio", name: "Radiohead" },
    frank: { id: "frank", name: "Frank Ocean" },
    khru: { id: "khru", name: "Khruangbin" },
    rosalia: { id: "rosalia", name: "Rosalía" }
};

var albumDefs = [
    { id: "ram", name: "Random Access Memories", artist: "daft", year: "2013", tracks: [
        ["Give Life Back to Music", 4, 34], ["The Game of Love", 5, 21], ["Giorgio by Moroder", 9, 4],
        ["Within", 3, 48], ["Instant Crush", 5, 37], ["Lose Yourself to Dance", 5, 53], ["Get Lucky", 6, 9]] },
    { id: "currents", name: "Currents", artist: "tame", year: "2015", tracks: [
        ["Let It Happen", 7, 47], ["Nangs", 1, 47], ["The Moment", 4, 15], ["Yes I'm Changing", 4, 30],
        ["Eventually", 5, 18], ["The Less I Know the Better", 3, 36], ["New Person, Same Old Mistakes", 6, 3]] },
    { id: "rainbows", name: "In Rainbows", artist: "radio", year: "2007", tracks: [
        ["15 Step", 3, 58], ["Bodysnatchers", 4, 2], ["Nude", 4, 15], ["Weird Fishes/Arpeggi", 5, 18], ["Reckoner", 4, 50]] },
    { id: "blonde", name: "Blonde", artist: "frank", year: "2016", tracks: [
        ["Nikes", 5, 14], ["Ivy", 4, 9], ["Pink + White", 3, 4], ["Self Control", 4, 9], ["Nights", 5, 7]] },
    { id: "discovery", name: "Discovery", artist: "daft", year: "2001", tracks: [
        ["One More Time", 5, 20], ["Aerodynamic", 3, 27], ["Digital Love", 4, 58], ["Harder, Better, Faster, Stronger", 3, 44]] },
    { id: "mordechai", name: "Mordechai", artist: "khru", year: "2020", tracks: [
        ["First Class", 4, 31], ["Time (You and I)", 4, 22], ["So We Won't Forget", 4, 15], ["Pelota", 3, 17]] },
    { id: "motomami", name: "MOTOMAMI", artist: "rosalia", year: "2022", tracks: [
        ["SAOKO", 2, 17], ["CANDY", 3, 13], ["LA FAMA", 3, 8], ["DESPECHÁ", 2, 37]] }
];

var albums = {};
var tracks = [];

function artistObj(key) {
    var a = artists[key];
    return { id: a.id, name: a.name, uri: "spotify:artist:" + a.id, type: "artist", images: [] };
}

function albumObj(def) {
    return { id: def.id, name: def.name, uri: "spotify:album:" + def.id, type: "album", album_type: "album",
        release_date: def.year, total_tracks: def.tracks.length, images: [], artists: [artistObj(def.artist)] };
}

albumDefs.forEach(function (def) {
    albums[def.id] = albumObj(def);
    def.tracks.forEach(function (t, i) {
        var id = def.id + "-" + i;
        tracks.push({ id: id, name: t[0], uri: "spotify:track:" + id, type: "track", duration_ms: ms(t[1], t[2]),
            track_number: i + 1, artists: [artistObj(def.artist)], album: albums[def.id] });
    });
});

function trackById(id) {
    for (var i = 0; i < tracks.length; i++)
        if (tracks[i].id === id)
            return tracks[i];
    return null;
}

function trackByUri(uri) {
    return trackById(uri.split(":").pop());
}

function albumTracks(albumId) {
    return tracks.filter(function (t) { return t.album.id === albumId; });
}

var me = { id: "island-user", display_name: "Island User", uri: "spotify:user:island-user", type: "user" };

function pick(list, start, count) {
    var out = [];
    for (var i = 0; i < count; i++)
        out.push(list[(start + i * 3) % list.length]);
    return out;
}

var playlists = [
    { id: "late", name: "Late night drive", owner: me, collaborative: false, tracks: pick(tracks, 4, 14) },
    { id: "focus", name: "Deep focus", owner: me, collaborative: false, tracks: pick(tracks, 9, 11) },
    { id: "kitchen", name: "Sunday kitchen", owner: { id: "friend", display_name: "Marta" }, collaborative: true, tracks: pick(tracks, 2, 9) },
    { id: "weekly", name: "Discover Weekly", owner: { id: "spotify", display_name: "Spotify" }, collaborative: false, tracks: pick(tracks, 1, 30) },
    { id: "run", name: "Running 170 bpm", owner: me, collaborative: false, tracks: pick(tracks, 6, 18) },
    { id: "empty", name: "New playlist", owner: me, collaborative: false, tracks: [] }
];

function playlistObj(p, withItems) {
    var o = { id: p.id, name: p.name, uri: "spotify:playlist:" + p.id, type: "playlist", collaborative: p.collaborative,
        description: "", owner: p.owner, images: [], items: { href: "", total: p.tracks.length } };
    if (withItems && (p.owner.id === me.id || p.collaborative))
        o.items.items = p.tracks.map(function (t) { return { added_at: "2026-01-01T00:00:00Z", item: t }; });
    return o;
}

function playlistById(id) {
    for (var i = 0; i < playlists.length; i++)
        if (playlists[i].id === id)
            return playlists[i];
    return null;
}

var liked = pick(tracks, 0, 22).filter(function (t, i, all) { return all.indexOf(t) === i; });
var recent = pick(tracks, 5, 8);

var devices = [
    { id: "dev-island", name: "Isla", type: "Computer", is_active: true, is_restricted: false, supports_volume: true, volume_percent: 62 },
    { id: "dev-phone", name: "Pixel 8", type: "Smartphone", is_active: false, is_restricted: false, supports_volume: true, volume_percent: 40 },
    { id: "dev-speaker", name: "Living room", type: "Speaker", is_active: false, is_restricted: false, supports_volume: true, volume_percent: 25 }
];

// Playback: a list of track ids and a cursor, like a context being played.
var player = {
    list: albumTracks("currents").map(function (t) { return t.id; }),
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
    return trackById(player.list[player.index]);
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

function error(status, message, reason) {
    var e = { status: status, message: message };
    if (reason)
        e.reason = reason;
    return { status: status, body: { error: e } };
}

function page(all, query, href, wrap) {
    var limit = parseInt(query.limit || "20");
    var offset = parseInt(query.offset || "0");
    var slice = all.slice(offset, offset + limit);
    var next = offset + limit < all.length ? "https://api.spotify.com/v1" + href + "?offset=" + (offset + limit) + "&limit=" + limit : null;
    return { status: 200, body: { href: href, items: slice.map(wrap || function (x) { return x; }), limit: limit, offset: offset, total: all.length, next: next, previous: null } };
}

function matches(text, q) {
    return text.toLowerCase().indexOf(q) >= 0;
}

function playerState() {
    var d = activeDevice();
    if (!d)
        return { status: 204, body: null };
    var t = currentTrack();
    return { status: 200, body: {
        device: d, shuffle_state: player.shuffle, repeat_state: player.repeat, timestamp: Date.now(),
        context: player.context, progress_ms: position(), is_playing: player.playing,
        item: t, currently_playing_type: "track" } };
}

// Starts playback the way PUT /me/player/play does: a context with an
// optional offset, or a list of uris.
function play(body) {
    body = body || {};
    if (body.context_uri) {
        var parts = body.context_uri.split(":");
        var kind = parts[1] === "user" ? "collection" : parts[1];
        var id = parts[parts.length - 1];
        var list = kind === "album" ? albumTracks(id)
            : kind === "playlist" ? (playlistById(id) || { tracks: [] }).tracks
            : kind === "artist" ? tracks.filter(function (t) { return t.artists[0].id === id; })
            : kind === "collection" ? liked : [];
        if (list.length === 0)
            return error(404, "Context not found");
        player.list = list.map(function (t) { return t.id; });
        player.context = { type: kind, uri: body.context_uri };
    } else if (body.uris) {
        player.list = body.uris.map(function (u) { return u.split(":").pop(); });
        player.context = null;
    }
    if (body.context_uri || body.uris) {
        player.index = 0;
        if (body.offset && body.offset.position !== undefined)
            player.index = body.offset.position;
        if (body.offset && body.offset.uri) {
            var at = player.list.indexOf(body.offset.uri.split(":").pop());
            player.index = Math.max(0, at);
        }
        player.positionMs = body.position_ms || 0;
    }
    player.playing = true;
    player.since = Date.now();
    return { status: 204, body: null };
}

function handle(method, path, query, body) {
    query = query || {};
    var q = (query.q || "").toLowerCase();
    var m;

    if (path === "/me")
        return { status: 200, body: me };

    if (path.indexOf("/me/player") === 0) {
        var command = method !== "GET";
        if (command && scenario === "premium")
            return error(403, "Player command failed: Premium required", "PREMIUM_REQUIRED");
        if (path === "/me/player/devices")
            return { status: 200, body: { devices: scenario === "noDevice" ? [] : devices } };
        if (path === "/me/player" && method === "PUT") {
            var target = devices.filter(function (d) { return d.id === body.device_ids[0]; })[0];
            if (!target)
                return error(404, "Device not found");
            devices.forEach(function (d) { d.is_active = d === target; });
            if (body.play)
                player.playing = true;
            player.since = Date.now();
            return { status: 204, body: null };
        }
        if (path === "/me/player" || path === "/me/player/currently-playing")
            return playerState();
        if (path === "/me/player/queue" && method === "GET") {
            var cur = activeDevice() ? currentTrack() : null;
            var upcoming = player.queued.map(trackById).concat(player.list.slice(player.index + 1).map(trackById));
            return { status: 200, body: { currently_playing: cur, queue: activeDevice() ? upcoming.slice(0, 20) : [] } };
        }
        if (path === "/me/player/recently-played")
            return page(recent, query, "/me/player/recently-played", function (t) { return { track: t, played_at: "2026-10-03T21:00:00Z" }; });

        var device = activeDevice();
        if (query.device_id) {
            device = devices.filter(function (d) { return d.id === query.device_id; })[0] || null;
            if (device)
                devices.forEach(function (d) { d.is_active = d === device; });
        }
        if (!device)
            return error(404, "Player command failed: No active device found", "NO_ACTIVE_DEVICE");

        if (path === "/me/player/play")
            return play(body);
        freeze();
        if (path === "/me/player/pause")
            player.playing = false;
        else if (path === "/me/player/next")
            advance(1);
        else if (path === "/me/player/previous")
            advance(position() > 3000 ? 0 : -1);
        else if (path === "/me/player/seek")
            player.positionMs = parseInt(query.position_ms);
        else if (path === "/me/player/volume")
            device.volume_percent = parseInt(query.volume_percent);
        else if (path === "/me/player/shuffle")
            player.shuffle = query.state === "true";
        else if (path === "/me/player/repeat")
            player.repeat = query.state;
        else if (path === "/me/player/queue")
            player.queued.push(query.uri.split(":").pop());
        else
            return error(404, "Service not found");
        return { status: 204, body: null };
    }

    if (path === "/search") {
        var limit = parseInt(query.limit || "5");
        if (limit > 10)
            return error(400, "Invalid limit");
        var types = (query.type || "").split(",");
        var res = {};
        var wrap = function (items) { return { href: "", items: items.slice(0, limit), limit: limit, offset: 0, total: items.length, next: null }; };
        if (types.indexOf("track") >= 0)
            res.tracks = wrap(tracks.filter(function (t) { return matches(t.name, q) || matches(t.artists[0].name, q) || matches(t.album.name, q); }));
        if (types.indexOf("artist") >= 0)
            res.artists = wrap(Object.keys(artists).map(artistObj).filter(function (a) { return matches(a.name, q); }));
        if (types.indexOf("album") >= 0)
            res.albums = wrap(albumDefs.map(function (d) { return albums[d.id]; }).filter(function (a) { return matches(a.name, q) || matches(a.artists[0].name, q); }));
        if (types.indexOf("playlist") >= 0) {
            var found = playlists.filter(function (p) { return matches(p.name, q); }).map(function (p) { return playlistObj(p, false); });
            // The live API sometimes returns null entries here; so does the mock.
            if (found.length > 0)
                found.splice(1, 0, null);
            res.playlists = wrap(found);
        }
        return { status: 200, body: res };
    }

    if (path === "/me/playlists")
        return page(playlists, query, "/me/playlists", function (p) { return playlistObj(p, false); });
    if (path === "/me/tracks")
        return page(liked, query, "/me/tracks", function (t) { return { added_at: "2026-01-01T00:00:00Z", track: t }; });

    if (path === "/me/library/contains") {
        var uris = (query.uris || "").split(",");
        return { status: 200, body: uris.map(function (u) { return liked.indexOf(trackByUri(u)) >= 0; }) };
    }
    if (path === "/me/library") {
        (query.uris || "").split(",").forEach(function (u) {
            var t = trackByUri(u);
            var at = liked.indexOf(t);
            if (method === "PUT" && t && at < 0)
                liked.unshift(t);
            if (method === "DELETE" && at >= 0)
                liked.splice(at, 1);
        });
        return { status: 200, body: null };
    }

    if ((m = path.match(/^\/playlists\/([^/]+)\/items$/))) {
        var pl = playlistById(m[1]);
        if (!pl)
            return error(404, "Not found");
        if (pl.owner.id !== me.id && !pl.collaborative)
            return error(403, "Forbidden");
        return page(pl.tracks, query, path, function (t) { return { added_at: "2026-01-01T00:00:00Z", item: t }; });
    }
    if ((m = path.match(/^\/albums\/([^/]+)\/tracks$/))) {
        var list = albumTracks(m[1]).map(function (t) {
            var copy = JSON.parse(JSON.stringify(t));
            delete copy.album;
            return copy;
        });
        return page(list, query, path);
    }
    if ((m = path.match(/^\/artists\/([^/]+)\/albums$/))) {
        var own = albumDefs.filter(function (d) { return d.artist === m[1]; }).map(function (d) { return albums[d.id]; });
        return page(own, query, path);
    }
    return error(404, "Service not found");
}
