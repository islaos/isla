// Mock Spotify response builders: errors, empty replies and paged lists.
.pragma library

function error(status, message, reason) {
    var e = { status: status, message: message };
    if (reason)
        e.reason = reason;
    return { status: status, body: { error: e } };
}

function ok(body) {
    return { status: 200, body: body };
}

function noContent() {
    return { status: 204, body: null };
}

function identity(x) {
    return x;
}

// One page of `all` as the API pages it: `limit`/`offset` from the query and
// a `next` URL while items remain; `wrap` maps each item.
function page(all, query, href, wrap) {
    var limit = parseInt(query.limit || "20");
    var offset = parseInt(query.offset || "0");
    var slice = all.slice(offset, offset + limit);
    var next = offset + limit < all.length ? "https://api.spotify.com/v1" + href + "?offset=" + (offset + limit) + "&limit=" + limit : null;
    return ok({ href: href, items: slice.map(wrap || identity), limit: limit, offset: offset, total: all.length, next: next, previous: null });
}
