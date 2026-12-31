// Show (podcast) drill-in page: hero, then the latest episodes.
.pragma library
.import "../../format.js" as Format
.import "../../rows/base.js" as Base
.import "../../rows/items.js" as Items
.import "../../rows/layout.js" as Layout
.import "../../rows/words.js" as Words
.import "../join.js" as Join
.import "uri.js" as Uri

function showHero(s, uri, saved) {
    return Layout.hero({
        kindLabel: Words.phrase(Words.PODCAST),
        title: s.name,
        facts: s.publisher || "",
        image: Base.bigImage(s.images),
        glyph: "show",
        uri: uri,
        play: { context_uri: uri },
        shuffle: false,
        save: { uri: uri, saved: saved },
    });
}

// Podcasts have no shuffle; their episodes play one by one.
function loadShow(env, arg, cb) {
    const uri = Uri.uriOf("show", arg);
    Join.gets(
        env.api,
        {
            show: { path: "/shows/" + arg.id },
            episodes: { path: "/shows/" + arg.id + "/episodes", query: { limit: 10 } },
            saved: Join.contains(uri),
        },
        (res) => {
            if (!res.show.ok) return Join.fail(cb, res.show.error, res.show.status);
            const s = res.show.body;
            const hero = showHero(s, s.uri || uri, Join.savedOf(res.saved));
            const episodes = res.episodes.ok ? Base.itemsOf(res.episodes.body).filter((e) => e.uri) : [];
            const art = Format.imageOf(s.images, 64);
            const rows =
                episodes.length > 0
                    ? [
                          Layout.header(Words.phrase(Words.EPISODES)),
                          ...episodes.map((e) => Items.episodeRow(e, undefined, art)),
                      ]
                    : [];
            cb(Join.page([hero, ...rows], "", rows.length === 0));
        }
    );
}
