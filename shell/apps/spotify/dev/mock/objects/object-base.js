// Mock Spotify object basics: cover URLs, links and the id, name and uri every object starts from.
.pragma library

var coverBase = Qt.resolvedUrl("../covers/").toString().replace(/^qrc:|^qs:@\//, "file:///");

function images(name) {
    if (!name)
        return [];
    return [
        { url: coverBase + name + "-300.png", width: 300, height: 300 },
        { url: coverBase + name + "-64.png", width: 64, height: 64 }
    ];
}

function link(type, id) {
    return { href: "https://api.spotify.com/v1/" + type + "s/" + id, external_urls: { spotify: "https://open.spotify.com/" + type + "/" + id } };
}

function base(type, id, name) {
    var l = link(type, id);
    return { id: id, name: name, type: type, uri: "spotify:" + type + ":" + id, href: l.href, external_urls: l.external_urls };
}

function byId(list) {
    var map = {};
    list.forEach(function (d) { map[d.id] = d; });
    return map;
}
