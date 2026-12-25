// Seeded random and invented names for the mock large library: songs, albums, artists and playlists, with every kind of start an A to Z index must handle.
.pragma library

function prng(seed) {
    var a = seed >>> 0;
    return function () {
        a = (a + 0x6d2b79f5) >>> 0;
        var t = Math.imul(a ^ (a >>> 15), a | 1);
        t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
}

function pick(r, list) {
    return list[Math.floor(r() * list.length)];
}

function between(r, lo, hi) {
    return lo + Math.floor(r() * (hi - lo + 1));
}

// FNV-1a, to pick a cover from an id.
function hash(text) {
    var h = 2166136261;
    for (var i = 0; i < text.length; i++) h = Math.imul(h ^ text.charCodeAt(i), 16777619);
    return h >>> 0;
}

var syllables = [
    "ma",
    "ré",
    "lu",
    "na",
    "ca",
    "ti",
    "so",
    "ra",
    "vi",
    "do",
    "ba",
    "ri",
    "ju",
    "pe",
    "ta",
    "lo",
    "ne",
    "sa",
    "gu",
    "fe",
    "mi",
    "bra",
    "cho",
    "vê",
    "rão",
    "lha",
    "nho",
    "ze",
    "mor",
    "len",
    "ash",
    "fel",
    "win",
    "dra",
    "kel",
    "tor",
    "bry",
    "ston",
    "vale",
    "mere",
    "quil",
    "hart",
    "ven",
    "rid",
    "sel",
    "thorn",
    "wyn",
];
var nouns = [
    "Noite",
    "Rio",
    "Vento",
    "Luz",
    "Mar",
    "Casa",
    "Sombra",
    "Serra",
    "Chuva",
    "Fog",
    "River",
    "Glass",
    "Ember",
    "Static",
    "Harbor",
    "Lantern",
    "Velvet",
    "Hollow",
    "Signal",
    "Tide",
];
var accented = ["Água", "Éter", "Ímã", "Óleo", "Último", "Árvore", "Êxodo", "Ícone", "Úmido", "Ônibus"];
var digits = ["1999", "7", "24 Horas", "3 da Manhã", "88", "2 Luas", "40 Graus", "101"];
var symbols = ["& ", "# ", "+ ", "... ", "(lado b) "];
var genres = [
    "indie",
    "MPB",
    "folk",
    "synthwave",
    "ambient",
    "bossa",
    "art pop",
    "eletrônica",
    "dream pop",
    "rock regional",
];
// Every 24th generated artist, from the 12th on: the starts a name index must handle.
var specialArtists = [
    "Élan Norte",
    "Órbita Clara",
    "Ícaro Lume",
    "Ângela Vira",
    "Úrsula Mareante",
    "3 Marias",
    "99 Luas",
    "&Co",
    "ventania mansa",
    "lua torta",
    "ハル",
    "ミナト",
    "Øster Vale",
];

function cap(w) {
    return w.charAt(0).toUpperCase() + w.slice(1);
}

function word(r) {
    var w = "";
    for (var n = between(r, 2, 3); n > 0; n--) w += pick(r, syllables);
    return w;
}

// A song or album title; a few start with an accent, a digit, a symbol or lowercase.
function title(r) {
    var roll = r();
    var plain =
        roll < 0.5 ? pick(r, nouns) + " " + cap(word(r)) : cap(word(r)) + (r() < 0.5 ? " " + pick(r, nouns) : "");
    if (roll < 0.06) return pick(r, accented) + " " + word(r);
    if (roll < 0.1) return pick(r, digits) + " " + cap(word(r));
    if (roll < 0.13) return pick(r, symbols) + cap(word(r));
    return roll < 0.17 ? plain.toLowerCase() : plain;
}

function artistName(r) {
    var roll = r();
    if (roll < 0.12) return "Os " + cap(word(r)) + "s";
    if (roll < 0.2) return "The " + cap(word(r)) + "s";
    return cap(word(r)) + " " + cap(word(r));
}

function playlistName(r) {
    var roll = r();
    if (roll < 0.2) return "Mix " + cap(word(r));
    if (roll < 0.35) return cap(word(r)) + " " + between(r, 2015, 2026);
    if (roll < 0.45) return "para " + word(r);
    return title(r);
}
