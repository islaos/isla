// Mock Spotify response builders: errors, empty replies, paged lists and the account-wide failures.
.pragma library

// A reply is { status, body, headers?, hang? }. `hang: true` means the
// request never answers (the transport must not call back); `status: 0` is a
// network failure, as XMLHttpRequest reports it.

function error(status, message, reason) {
    var e = { status: status, message: message };
    if (reason) e.reason = reason;
    return { status: status, body: { error: e } };
}

function ok(body) {
    return { status: 200, body: body };
}

function noContent() {
    return { status: 204, body: null };
}

function hang() {
    return { status: 0, body: null, hang: true };
}

function offline() {
    return { status: 0, body: null };
}

function rateLimited(seconds) {
    var r = error(429, "API rate limit exceeded");
    r.headers = { "Retry-After": String(seconds) };
    return r;
}

function expired() {
    return error(401, "invalid_grant");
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
    var url = "https://api.spotify.com/v1" + href;
    var next = offset + limit < all.length ? url + "?offset=" + (offset + limit) + "&limit=" + limit : null;
    var previous = offset > 0 ? url + "?offset=" + Math.max(0, offset - limit) + "&limit=" + limit : null;
    return ok({
        href: url,
        items: slice.map(wrap || identity),
        limit: limit,
        offset: offset,
        total: all.length,
        next: next,
        previous: previous,
    });
}

// 400 "Invalid limit" when `limit` is above `max`, as the live API answers.
function badLimit(query, max) {
    var limit = parseInt(query.limit || "0");
    return limit > max || limit < 0 ? error(400, "Invalid limit") : null;
}
