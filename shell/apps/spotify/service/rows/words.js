// The words Spotify's pages are built from: rows keep English for logic, and views translate them from `say`.
.pragma library
.import "../../../../services/i18n/fill.js" as Fill
.import "../../../../services/i18n/locale.js" as Lang
.import "dates.js" as Dates

const LIKED_SONGS = QT_TRID_NOOP("spotify.words.likedSongs");
const YOUR_PLAYLISTS = QT_TRID_NOOP("spotify.words.yourPlaylists");
const YOUR_ALBUMS = QT_TRID_NOOP("spotify.words.yourAlbums");
const YOUR_ARTISTS = QT_TRID_NOOP("spotify.words.yourArtists");
const FOLLOWED = QT_TRID_NOOP("spotify.words.artistsYouFollow");
const JUMP_BACK_IN = QT_TRID_NOOP("spotify.words.jumpBackIn");
const TOP_SONGS = QT_TRID_NOOP("spotify.words.yourTopSongsThisMonth");
const ONLY_YOU = QT_TRID_NOOP("spotify.words.onlyYouSeeThis");
const MOST_PLAYED = QT_TRID_NOOP("spotify.words.yourMostPlayed");
const FROM_HISTORY = QT_TRID_NOOP("spotify.words.fromYourHistory");
const SONGS = QT_TRID_NOOP("spotify.words.songs");
const ARTISTS = QT_TRID_NOOP("spotify.words.artists");
const ALBUMS = QT_TRID_NOOP("spotify.words.albums");
const PLAYLISTS = QT_TRID_NOOP("spotify.words.playlists");
const PODCASTS = QT_TRID_NOOP("spotify.words.podcasts");
const SINGLES = QT_TRID_NOOP("spotify.words.singlesAndEps");
const EPISODES = QT_TRID_NOOP("spotify.words.episodes");
const ALBUM = QT_TRID_NOOP("spotify.words.album");
const SINGLE = QT_TRID_NOOP("spotify.words.single");
const ARTIST = QT_TRID_NOOP("spotify.words.artist");
const PLAYLIST = QT_TRID_NOOP("spotify.words.playlist");
const PODCAST = QT_TRID_NOOP("spotify.words.podcast");
const COLLABORATIVE = QT_TRID_NOOP("spotify.words.collaborativePlaylist");
const PLAYLIST_BY = QT_TRID_NOOP("spotify.words.playlist2");
const PODCAST_BY = QT_TRID_NOOP("spotify.words.podcast2");
const PLAYING_NOW = QT_TRID_NOOP("spotify.words.playingNow");
const PLAYING = QT_TRID_NOOP("spotify.words.playing");
const SKIP_TO = QT_TRID_NOOP("spotify.words.skipTo");
const NEXT_FROM = QT_TRID_NOOP("spotify.words.nextFrom");
const SET_BY_SPOTIFY = QT_TRID_NOOP("spotify.words.setBySpotify");
const QUEUED_BY_YOU = QT_TRID_NOOP("spotify.words.queuedByYou");
const TODAY = QT_TRID_NOOP("spotify.words.today");
const YESTERDAY = QT_TRID_NOOP("spotify.words.yesterday");
const MINUTES_AGO = QT_TRID_NOOP("spotify.words.minAgo");
const HOURS_AGO = QT_TRID_NOOP("spotify.words.hAgo");
const LOCKED_TITLE = QT_TRID_NOOP("spotify.words.spotifyDoesntListThisPlaylists");
const LOCKED_TEXT = QT_TRID_NOOP("spotify.words.itOnlyListsSongsOf");

// The kind names a drilled page stores as plain English text.
function kind(label) {
    const kinds = [ALBUM, SINGLE, ARTIST, PLAYLIST, PODCAST, COLLABORATIVE];
    const key = kinds.find((k) => k === label || qsTrId("en:" + k) === label);
    return key ? qsTrId(key) : label || "";
}

// Phrases: a sentence with values, a count of things, a date, or a list of those.
function phrase(source, ...values) {
    return { p: source, v: values };
}

function count(unit, n) {
    return { unit: unit, n: n };
}

function join(sep, parts) {
    return { sep: sep, parts: parts };
}

function plural(unit, n) {
    if (unit === "song") return qsTrId("spotify.words.nSongS", n);
    if (unit === "artist") return qsTrId("spotify.words.nArtistS", n);
    if (unit === "album") return qsTrId("spotify.words.nAlbumS", n);
    return qsTrId("spotify.words.nPlaylistS", n);
}

function counted(x, translated) {
    const locale = translated ? Lang.chosen() : Qt.locale();
    const number = x.n === 1 ? "1" : Number(x.n).toLocaleString(locale, "f", 0);
    if (translated) return plural(x.unit, x.n).replace(String(x.n), number);
    return number + " " + x.unit + (x.n === 1 ? "" : "s");
}

function render(x, translated) {
    if (typeof x !== "object") return x;
    if (x.unit !== undefined) return counted(x, translated);
    if (x.parts !== undefined) return x.parts.map((part) => render(part, translated)).join(x.sep);
    if (x.date !== undefined) return Dates.short(x.date, translated);
    if (x.weekday !== undefined) return Dates.weekday(x.weekday, translated);
    const values = x.v.map((value) => render(value, translated));
    return Fill.fill(qsTrId(translated ? x.p : "en:" + x.p), values);
}

function english(x) {
    return render(x, false);
}

function isPhrase(x) {
    if (!x || typeof x !== "object") return false;
    return [x.p, x.unit, x.parts, x.date, x.weekday].some((part) => part !== undefined);
}

// Stores a phrase in a row: the English in the field, the phrase in `say`.
function set(row, field, value) {
    row[field] = english(value);
    row.say = Object.assign({}, row.say, { [field]: value });
    return row;
}

// The same for every field of a new row that holds a phrase.
function put(row) {
    for (const field of Object.keys(row)) if (isPhrase(row[field])) set(row, field, row[field]);
    return row;
}

// What a view shows for a row's field.
function of(row, field) {
    if (!row) return "";
    return row.say && row.say[field] !== undefined ? render(row.say[field], true) : row[field] || "";
}
