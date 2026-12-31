// Runs Spotify requests in parallel and answers once, and builds load() results.
.pragma library

// Runs every task (a function taking a done(value) callback) at once and
// calls cb with their values in order when the last one finishes.
function parallel(tasks, cb) {
    const out = new Array(tasks.length);
    let left = tasks.length;
    if (left === 0) {
        cb(out);
        return;
    }
    tasks.forEach((task, i) =>
        task((value) => {
            out[i] = value;
            left -= 1;
            if (left === 0) cb(out);
        })
    );
}

// One GET: done({ ok, status, body, error }).
function get(api, req, done) {
    // i18n: not text
    api.request("GET", req.path, { query: req.query || {} }, (status, body, err) => {
        const ok = status === 200 && body !== null && body !== undefined;
        done({ ok: ok, status: status, body: body, error: ok ? "" : err || api.errorText(status, body) });
    });
}

// requests: { name: { path, query } }; cb({ name: answer }) once all are in.
function gets(api, requests, cb) {
    const keys = Object.keys(requests);
    parallel(
        keys.map((k) => (done) => get(api, requests[k], done)),
        (answers) => {
            const res = {};
            keys.forEach((k, i) => (res[k] = answers[i]));
            cb(res);
        }
    );
}

// The load() result: { rows, next, error }, plus `empty: true` for a drill
// page that holds only its hero.
function page(rows, next, empty) {
    const res = { rows: rows, next: next || "", error: "" };
    if (empty) res.empty = true;
    return res;
}

// `missing`: Spotify says the thing is gone (404), so a restored page
// falls back to the one under it.
function fail(cb, error, status) {
    cb({ rows: [], next: "", error: error, missing: status === 404 });
}

// Whether the item at `uri` is in the library, from a /me/library/contains answer.
function savedOf(answer) {
    return answer.ok && Array.isArray(answer.body) && answer.body[0] === true;
}

function contains(uri) {
    return { path: "/me/library/contains", query: { uris: uri } };
}
