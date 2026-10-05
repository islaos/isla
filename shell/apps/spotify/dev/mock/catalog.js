// Mock Spotify fixtures: artists, albums, tracks, playlists and liked songs.
.pragma library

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

// Whether the user may read the playlist's items (own or collaborative).
function canReadItems(p) {
    return p.owner.id === me.id || p.collaborative;
}

function playlistObj(p, withItems) {
    var o = { id: p.id, name: p.name, uri: "spotify:playlist:" + p.id, type: "playlist", collaborative: p.collaborative,
        description: "", owner: p.owner, images: [], items: { href: "", total: p.tracks.length } };
    if (withItems && canReadItems(p))
        o.items.items = p.tracks.map(function (t) { return { added_at: "2026-01-01T00:00:00Z", item: t }; });
    return o;
}

function playlistById(id) {
    for (var i = 0; i < playlists.length; i++)
        if (playlists[i].id === id)
            return playlists[i];
    return null;
}

// Liked songs: mutated in place by PUT/DELETE /me/library.
var liked = pick(tracks, 0, 22).filter(function (t, i, all) { return all.indexOf(t) === i; });
var recent = pick(tracks, 5, 8);
