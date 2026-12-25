// Row builders, layout: section headers, card rows, the drill page's hero and the locked note.
.pragma library
.import "base.js" as Base

function header(title, side, key) {
    return { kind: "header", key: key || "h:" + title, title: title, side: side || "" };
}

// A row of cards: items { key, title, subtitle, image, mosaic, round, glyph, uri, play, open }.
function cards(key, items) {
    return { kind: "cards", key: key, items: items };
}

function artistCard(a) {
    const image = Base.bigImage(a.images);
    return {
        key: a.uri,
        title: a.name,
        subtitle: "Artist",
        image: image,
        mosaic: [],
        round: true,
        glyph: "artist",
        uri: a.uri,
        play: { context_uri: a.uri },
        open: Base.openOf("artist", a, image),
    };
}

// A drill page's head: play (spec or null), shuffle (bool), save (null or { uri, saved }).
function hero(fields) {
    return Object.assign(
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
}

function lockedNote() {
    return {
        kind: "note",
        key: "note",
        glyph: "lock",
        title: "Spotify doesn\u2019t list this playlist\u2019s songs",
        text: "It only lists songs of playlists you own. Playing it works as usual.",
    };
}
