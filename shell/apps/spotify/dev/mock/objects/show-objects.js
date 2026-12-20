// Mock Spotify show and episode objects as Web API JSON.
.pragma library
.import "../catalog.js" as Catalog
.import "object-base.js" as Base

function showSimple() {
    var s = Catalog.show;
    var o = Base.base("show", s.id, s.name);
    o.publisher = s.publisher;
    o.description = s.description;
    o.media_type = "audio";
    o.total_episodes = Catalog.episodes.length;
    o.images = Base.images("show-" + s.id);
    return o;
}

function episodeOf(e, simplified) {
    var o = Base.base("episode", e.id, e.name);
    o.description = e.description;
    o.duration_ms = e.durationMs;
    o.release_date = e.releaseDate;
    o.release_date_precision = "day";
    o.images = Base.images("show-" + Catalog.show.id);
    o.is_playable = true;
    o.language = "pt-BR";
    if (!simplified)
        o.show = showSimple();
    return o;
}
