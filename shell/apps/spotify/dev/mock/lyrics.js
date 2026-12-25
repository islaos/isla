// Mock LRCLIB: the fake catalog's lyrics records, answering /api/get and /api/search offline.
.pragma library

// Ported from the design mock's data.js (invented lyrics). Records are
// LRCLIB shaped; the word-synced one carries a Lyricsfile whose word times
// spread each line over its words, as the mock does. `mode` is ok, offline
// (every request fails as a network error) or hang (requests never answer).

var mode = "ok";

var SAL_LRC =
    "[00:12.40] O sol desceu devagar no mar\n[00:17.10] e eu fiquei com o sal na pele\n" +
    "[00:22.30] guardei o resto do teu olhar\n[00:27.60] num bolso que a maré não leve\n[00:33.00]\n" +
    "[00:41.20] Se a correnteza me chamar\n[00:46.00] eu vou sem medo de voltar\n" +
    "[00:50.80] que o mundo inteiro cabe aqui\n[00:55.50] no pouco espaço entre eu e ti\n" +
    "[01:01.00] Sal na pele, luz no cais\n[01:05.40] cada onda diz um pouco mais\n" +
    "[01:10.20] Sal na pele, nada mais\n[01:14.60] o que é do mar não volta atrás\n[01:20.00]\n" +
    "[01:34.20] A noite acende o farol\n[01:38.90] e a cidade inteira dorme\n" +
    "[01:43.70] mas o teu nome, feito anzol\n[01:48.30] me puxa forte e me transforma\n" +
    "[01:54.00] Se a correnteza me chamar\n[01:58.70] eu vou sem medo de voltar\n" +
    "[02:03.40] que o mundo inteiro cabe aqui\n[02:08.10] no pouco espaço entre eu e ti\n" +
    "[02:13.50] Sal na pele, luz no cais\n[02:17.90] cada onda diz um pouco mais\n" +
    "[02:22.60] Sal na pele, nada mais\n[02:27.00] o que é do mar não volta atrás\n[02:32.40]\n" +
    "[03:05.00] Ê, maré, me leva\n[03:10.20] Ê, maré, me deixa\n" +
    "[03:15.40] voltar pra areia quando o dia nascer\n[03:22.00] Sal na pele, luz no cais\n" +
    "[03:26.40] cada onda diz um pouco mais\n[03:31.20] Sal na pele, nada mais\n" +
    "[03:35.60] o que é do mar não volta atrás\n[03:42.00]";

var GLASS_LRC =
    "[00:18.00] Out past the glass horizon\n[00:22.50] the city hums in blue\n" +
    "[00:27.00] I keep a light on, keep a light on\n[00:31.80] for the ghost of me and you\n" +
    "[00:37.20] Headlights on the water\n[00:41.60] radio low and slow\n" +
    "[00:46.10] every song is a harbor\n[00:50.50] every harbor lets you go\n[00:56.00]\n" +
    "[01:12.00] So drive, drive, the night is wide\n[01:16.40] nothing here but neon tide\n" +
    "[01:21.00] out past the glass horizon\n[01:25.60] we were never meant to hide\n[01:31.00]\n" +
    "[01:48.00] Out past the glass horizon\n[01:52.50] the city hums in blue";

var PLAIN_FOG =
    "Fog on the line at morning\nthe cedar keeps its breath\nI walked the quiet weather\n" +
    "and counted every step\n\nLantern on the hill road\na window and a name\n" +
    "the fog will take the river\nand give it back the same\n\nHold on, hold on\n" +
    "the morning comes in slow\nhold on, hold on\nthere is nowhere else to go";

var CORRENTEZA_LRC =
    "[00:09.00] Correnteza, me leva\n[00:14.20] pra onde o rio quiser\n" +
    "[00:19.60] que eu não sei mais nadar contra\n[00:24.80] tudo aquilo que eu não sei";

function stripStamps(lrc) {
    return lrc.replace(/\[[^\]]+\] ?/g, "");
}

function lrcLines(lrc) {
    return lrc.split("\n").map(function (raw) {
        var m = raw.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s?(.*)$/);
        return { t: Math.round((parseInt(m[1]) * 60 + parseFloat(m[2])) * 1000), text: m[3].trim() };
    });
}

// A single-quoted YAML scalar (a quote inside doubles).
function quote(text) {
    var q = "'";
    return q + text.split(q).join(q + q) + q;
}

// The mock's word spread: 92% of the line (at most 4.2 s), weighted by length.
function wordYaml(line, end) {
    var words = line.text.split(/\s+/);
    var span = Math.min(end - line.t, 4200) * 0.92;
    var weight = words.map(function (w) {
        return 0.6 + w.length * 0.12;
    });
    var total = weight.reduce(function (a, b) {
        return a + b;
    }, 0);
    var starts = [];
    var acc = line.t;
    for (var k = 0; k < words.length; k++) {
        starts.push(Math.round(acc));
        acc += (weight[k] / total) * span;
    }
    var out = "  words:\n";
    for (var j = 0; j < words.length; j++) {
        var stop = j + 1 < words.length ? starts[j + 1] : Math.min(end, starts[j] + 900);
        out += "  - text: " + quote(words[j] + (j + 1 < words.length ? " " : "")) + "\n";
        out += "    start_ms: " + starts[j] + "\n    end_ms: " + stop + "\n";
    }
    return out;
}

function lyricsfile(title, artist, lrc) {
    var lines = lrcLines(lrc);
    var out = "version: '1.0'\nmetadata:\n  title: " + quote(title) + "\n  artist: " + quote(artist) + "\nlines:\n";
    lines.forEach(function (line, i) {
        var end = i + 1 < lines.length ? lines[i + 1].t : line.t + 4000;
        out += "- text: " + quote(line.text) + "\n  start_ms: " + line.t + "\n  end_ms: " + end + "\n";
        if (line.text !== "") out += wordYaml(line, end);
    });
    return out;
}

function record(id, track, artist, album, duration, extra) {
    var rec = {
        id: id,
        name: track,
        trackName: track,
        artistName: artist,
        albumName: album,
        duration: duration,
        instrumental: false,
        hasWordSync: false,
        syncedLyrics: null,
        plainLyrics: null,
        lyricsfile: null,
    };
    for (var k in extra) rec[k] = extra[k];
    return rec;
}

var RECORDS = [
    record(41207, "Sal na Pele", "Maré Alta", "Correnteza", 252, {
        hasWordSync: true,
        syncedLyrics: SAL_LRC,
        plainLyrics: stripStamps(SAL_LRC),
        lyricsfile: lyricsfile("Sal na Pele", "Maré Alta", SAL_LRC),
    }),
    record(39810, "Glass Horizon", "Lumen Drift", "Neon Coast", 284, {
        syncedLyrics: GLASS_LRC,
        plainLyrics: stripStamps(GLASS_LRC),
    }),
    record(41208, "Correnteza", "Maré Alta", "Correnteza", 303, {
        syncedLyrics: CORRENTEZA_LRC,
        plainLyrics: stripStamps(CORRENTEZA_LRC),
    }),
    record(22114, "Fog Line", "Hollow Pines", "Quiet Weather", 280, { plainLyrics: PLAIN_FOG }),
    record(39812, "Static Bloom", "Lumen Drift", "Neon Coast", 312, { instrumental: true }),
];

function setMode(next) {
    mode = next === "offline" || next === "hang" ? next : "ok";
}

function find(query) {
    var name = (query.track_name || "").toLowerCase();
    var artist = (query.artist_name || "").toLowerCase();
    return RECORDS.filter(function (r) {
        return r.trackName.toLowerCase() === name && r.artistName.toLowerCase() === artist;
    });
}

// { status, body } as LRCLIB answers `path` (/api/get, /api/search); status
// 0 is a network error; null means the request hangs.
function handle(path, query) {
    if (mode === "hang") return null;
    if (mode === "offline") return { status: 0, body: null };
    var hits = find(query);
    if (path === "/api/search") return { status: 200, body: hits };
    if (path === "/api/get" && hits.length > 0) return { status: 200, body: hits[0] };
    return { status: 404, body: { code: 404, name: "TrackNotFound", message: "Failed to find specified track" } };
}
