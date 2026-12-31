// Album drill-in page: hero with facts, then the track rows.
.pragma library
.import "../../format.js" as Format
.import "../../rows/base.js" as Base
.import "../../rows/items.js" as Items
.import "../../rows/layout.js" as Layout
.import "../../rows/words.js" as Words
.import "../join.js" as Join
.import "../lists.js" as Lists
.import "uri.js" as Uri

function albumHero(a, saved) {
    const tracks = a.tracks || {};
    const n = a.total_tracks || tracks.total || 0;
    // The total time adds up only when every track is on the first page.
    const time = tracks.next || !tracks.items ? "" : Base.mins(Base.sumMs(tracks.items));
    const songs = Words.join(
        ", ",
        [Words.count("song", n), time].filter((x) => x)
    );
    return Layout.hero({
        kindLabel: Words.phrase(Items.albumLabel(a)),
        title: a.name,
        facts: Words.join(
            " \u00b7 ",
            [Base.names(a.artists), Base.yearOf(a.release_date), songs].filter((x) => x)
        ),
        image: Base.bigImage(a.images),
        glyph: "album",
        uri: a.uri,
        play: { context_uri: a.uri },
        shuffle: true,
        save: { uri: a.uri, saved: saved },
    });
}

function loadAlbum(env, arg, cb) {
    const uri = Uri.uriOf("album", arg);
    Join.gets(env.api, { album: { path: "/albums/" + arg.id }, saved: Join.contains(uri) }, (res) => {
        if (!res.album.ok) return Join.fail(cb, res.album.error, res.album.status);
        const a = res.album.body;
        const rows = Lists.albumTrackRows(a.tracks, a.uri || uri, Format.imageOf(a.images, 64) || arg.image || "");
        const total = a.tracks && typeof a.tracks.total === "number" ? a.tracks.total : rows.length;
        cb(Lists.pagedResult([albumHero(a, Join.savedOf(res.saved)), ...rows], 1, total, rows.length === 0));
    });
}
