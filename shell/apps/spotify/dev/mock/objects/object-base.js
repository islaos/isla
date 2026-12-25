// Mock Spotify object basics: cover URLs, links and the id, name and uri every object starts from.
.pragma library

var coverBase = Qt.resolvedUrl("../covers/")
    .toString()
    .replace(/^qrc:|^qs:@\//, "file:///");

function images(name) {
    if (!name) return [];
    // covers/<kind>s/<size>px/, the liked songs cover among the playlists.
    var kind = name.split("-")[0];
    var folder = coverBase + (kind === "liked" ? "playlist" : kind) + "s/";
    return [300, 64].map(function (size) {
        return { url: folder + size + "px/" + name + "-" + size + ".png", width: size, height: size };
    });
}

function link(type, id) {
    return {
        href: "https://api.spotify.com/v1/" + type + "s/" + id,
        external_urls: { spotify: "https://open.spotify.com/" + type + "/" + id },
    };
}

function base(type, id, name) {
    var l = link(type, id);
    return {
        id: id,
        name: name,
        type: type,
        uri: "spotify:" + type + ":" + id,
        href: l.href,
        external_urls: l.external_urls,
    };
}

function byId(list) {
    var map = {};
    list.forEach(function (d) {
        map[d.id] = d;
    });
    return map;
}
