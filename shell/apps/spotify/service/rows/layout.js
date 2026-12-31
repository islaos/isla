// Row builders, layout: section headers, card rows, the drill page's hero and the locked note.
.pragma library
.import "base.js" as Base
.import "words.js" as Words

function header(title, side, key) {
    const row = Words.put({ kind: "header", title: title, side: side || "" });
    row.key = key || "h:" + row.title;
    return row;
}

// A header with a count of things at its side.
function countHeader(source, unit, n) {
    return header(Words.phrase(source), Words.count(unit, n));
}

// "12 songs", with the rest of the facts after it when there is any.
function countFacts(unit, n, rest) {
    return Words.join(
        " \u00b7 ",
        [Words.count(unit, n), rest].filter((x) => x)
    );
}

function contextSubtitle(info, likedTotal) {
    if (info.kind === "liked")
        return likedTotal === null ? Words.phrase(Words.PLAYLIST) : Words.count("song", likedTotal); // i18n: not text
    if (info.kind === "album") return info.artists;
    const names = { playlist: Words.PLAYLIST, artist: Words.ARTIST, show: Words.PODCAST };
    return Words.phrase(names[info.kind]);
}

// The card of a played context (contexts.js); `open` is what Enter drills into.
function contextCard(info, likedTotal, open) {
    return Words.put({
        key: info.uri,
        title: info.said || info.title,
        subtitle: contextSubtitle(info, likedTotal),
        image: info.image,
        mosaic: [],
        round: info.kind === "artist",
        glyph: info.kind,
        uri: info.uri,
        play: { context_uri: info.uri },
        open: open,
    });
}

// A row of cards: items { key, title, subtitle, image, mosaic, round, glyph, uri, play, open }.
function cards(key, items) {
    return { kind: "cards", key: key, items: items }; // i18n: not text
}

function artistCard(a) {
    const image = Base.bigImage(a.images);
    return Words.put({
        key: a.uri,
        title: a.name,
        subtitle: Words.phrase(Words.ARTIST),
        image: image,
        mosaic: [],
        round: true,
        glyph: "artist",
        uri: a.uri,
        play: { context_uri: a.uri },
        open: Base.openOf("artist", a, image),
    });
}

// A drill page's head: play (spec or null), shuffle (bool), save (null or { uri, saved }).
function hero(fields) {
    const made = Object.assign(
        {
            kind: "hero",
            key: "hero",
            kindLabel: "",
            title: "",
            facts: "",
            image: "",
            mosaic: [],
            round: false,
            glyph: "",
            uri: "",
            play: null,
            shuffle: false,
            save: null,
            open: null,
        },
        fields
    );
    return Words.put(made);
}

function lockedNote() {
    return Words.put({
        kind: "note",
        key: "note",
        glyph: "lock",
        title: Words.phrase(Words.LOCKED_TITLE),
        text: Words.phrase(Words.LOCKED_TEXT),
    });
}
