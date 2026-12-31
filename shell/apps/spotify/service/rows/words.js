// The words Spotify's pages are built from: rows keep English for logic, and views translate them from `say`.
.pragma library
.import "../../../../services/i18n/fill.js" as Fill
.import "../../../../services/i18n/locale.js" as Lang
.import "dates.js" as Dates

const LIKED_SONGS = QT_TR_NOOP("Liked Songs");
const YOUR_PLAYLISTS = QT_TR_NOOP("Your playlists");
const YOUR_ALBUMS = QT_TR_NOOP("Your albums");
const YOUR_ARTISTS = QT_TR_NOOP("Your artists");
const FOLLOWED = QT_TR_NOOP("Artists you follow");
const JUMP_BACK_IN = QT_TR_NOOP("Jump back in");
const TOP_SONGS = QT_TR_NOOP("Your top songs this month");
const ONLY_YOU = QT_TR_NOOP("only you see this");
const MOST_PLAYED = QT_TR_NOOP("Your most played");
const FROM_HISTORY = QT_TR_NOOP("from your history");
const SONGS = QT_TR_NOOP("Songs");
const ARTISTS = QT_TR_NOOP("Artists");
const ALBUMS = QT_TR_NOOP("Albums");
const PLAYLISTS = QT_TR_NOOP("Playlists");
const PODCASTS = QT_TR_NOOP("Podcasts");
const SINGLES = QT_TR_NOOP("Singles and EPs");
const EPISODES = QT_TR_NOOP("Episodes");
const ALBUM = QT_TR_NOOP("Album");
const SINGLE = QT_TR_NOOP("Single");
const ARTIST = QT_TR_NOOP("Artist");
const PLAYLIST = QT_TR_NOOP("Playlist");
const PODCAST = QT_TR_NOOP("Podcast");
const COLLABORATIVE = QT_TR_NOOP("Collaborative playlist");
const PLAYLIST_BY = QT_TR_NOOP("Playlist · %1");
const PODCAST_BY = QT_TR_NOOP("Podcast · %1");
const PLAYING_NOW = QT_TR_NOOP("Playing now");
const PLAYING = QT_TR_NOOP("Playing");
const SKIP_TO = QT_TR_NOOP("Skip to");
const NEXT_FROM = QT_TR_NOOP("Next from %1");
const SET_BY_SPOTIFY = QT_TR_NOOP("set by Spotify");
const QUEUED_BY_YOU = QT_TR_NOOP("Queued by you");
const TODAY = QT_TR_NOOP("Today");
const YESTERDAY = QT_TR_NOOP("Yesterday");
const MINUTES_AGO = QT_TR_NOOP("%1 min ago");
const HOURS_AGO = QT_TR_NOOP("%1 h ago");
const LOCKED_TITLE = QT_TR_NOOP("Spotify doesn’t list this playlist’s songs");
const LOCKED_TEXT = QT_TR_NOOP("It only lists songs of playlists you own. Playing it works as usual.");

// The kind names a drilled page stores as plain text.
function kind(label) {
    return [ALBUM, SINGLE, ARTIST, PLAYLIST, PODCAST, COLLABORATIVE].indexOf(label) >= 0 ? qsTr(label) : label || "";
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
    if (unit === "song") return qsTr("%n song(s)", "", n);
    if (unit === "artist") return qsTr("%n artist(s)", "", n);
    if (unit === "album") return qsTr("%n album(s)", "", n);
    return qsTr("%n playlist(s)", "", n);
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
    return Fill.fill(translated ? qsTr(x.p) : x.p, values);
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
