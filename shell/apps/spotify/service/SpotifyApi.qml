// Spotify Web API transport: authorized XMLHttpRequest calls with token refresh, network and rate-limit state, and the mock backend.
import QtQuick
import Quickshell
import "../dev/mock-backend.js" as Mock
import "library/writes.js" as Writes

// Calls api.spotify.com with XMLHttpRequest, or dev/mock-backend.js when
// `mock` is on. Only endpoints still open to Development Mode apps after
// the February 2026 changes are used.
Scope {
    id: api

    required property SpotifyAuth auth
    required property bool mock
    // In mock mode: how long a GET takes, to see loading states.
    property int mockLatency: 160
    // No polling before this time (ms): Spotify asked to back off (429), or
    // the network is down and the next attempt waits (2, 4, 8, ... 30 s).
    property real backoffUntil: 0
    // False once a request fails without an answer (status 0), true again on any answer.
    property bool online: true
    // True while a 429 backoff runs; backoffEnded() fires when it is over.
    property bool rateLimited: false
    property int _offlineStep: 0

    signal backoffEnded

    property var _mockQueue: []
    // The last library write Isla made (a like, a save, a playlist change):
    // the browser's page keys it makes stale (library/writes.js), the uris
    // it named and whether it removed them.
    property var lastWrite: ({
            serial: 0,
            keys: [],
            uris: [],
            removed: false
        })

    readonly property string base: "https://api.spotify.com/v1"

    function splitUrl(url) {
        let rest = url.indexOf(base) === 0 ? url.substring(base.length) : url;
        const query = {};
        const at = rest.indexOf("?");
        if (at >= 0) {
            for (const pair of rest.substring(at + 1).split("&")) {
                if (pair === "")
                    continue;
                const eq = pair.indexOf("=");
                query[decodeURIComponent(pair.substring(0, eq))] = decodeURIComponent(pair.substring(eq + 1).replace(/\+/g, " "));
            }
            rest = rest.substring(0, at);
        }
        return { path: rest, query: query };
    }

    function errorText(status, body) {
        const e = body && body.error;
        if (status === 0)
            return "Can\u2019t reach Spotify";
        if (e && e.reason === "PREMIUM_REQUIRED")
            return "Playing from Isla needs Spotify Premium";
        if (e && e.reason === "NO_ACTIVE_DEVICE")
            return "No device online to play on";
        if (status === 429)
            return "Spotify asked to slow down. Back in " + Math.max(1, Math.ceil((backoffUntil - Date.now()) / 1000)) + " s.";
        if (e && e.message)
            return "Spotify: " + e.message;
        return "Spotify answered " + status + ".";
    }

    // The Icons name that goes with errorText() in a notice.
    function errorGlyph(status, body) {
        const reason = body && body.error ? body.error.reason : "";
        return status === 0 ? "wifiOff" : reason === "PREMIUM_REQUIRED" ? "crown" : reason === "NO_ACTIVE_DEVICE" ? "speakerOff" : status === 429 ? "timerSand" : "alert";
    }

    // Network and rate-limit state from every answer. `retryAfter` is the
    // Retry-After header (seconds) of a 429.
    function note(status, retryAfter) {
        if (status === 0) {
            online = false;
            _offlineStep = Math.min(30, _offlineStep === 0 ? 2 : _offlineStep * 2);
            backoffUntil = Date.now() + _offlineStep * 1000;
            return;
        }
        online = true;
        _offlineStep = 0;
        if (status !== 429)
            return;
        backoffUntil = Date.now() + Math.max(1, parseInt(retryAfter || "5") || 5) * 1000;
        rateLimited = true;
        backoffTimer.interval = Math.max(1, backoffUntil - Date.now());
        backoffTimer.restart();
    }

    // cb(status, body, errorMessage). `path` may be a full API URL (paging).
    function request(method, path, opts, cb) {
        opts = opts || {};
        cb = cb || function () {};
        const split = splitUrl(path);
        const query = Object.assign({}, split.query, opts.query || {});
        const stale = opts.retried ? [] : Writes.staleKeys(method, split.path, query);
        if (stale.length > 0) {
            const done = cb;
            cb = (status, body, err) => {
                if (status >= 200 && status < 300)
                    api.lastWrite = { serial: api.lastWrite.serial + 1, keys: stale, uris: String(query.uris || "").split(",").filter(u => u), removed: method === "DELETE" };
                done(status, body, err);
            };
        }

        if (!auth.enabled) {
            cb(401, null, "Spotify is off in Island settings.");
            return;
        }
        if (mock) {
            _mockQueue.push({ due: Date.now() + (method === "GET" ? mockLatency : 60), method: method, path: split.path, query: query, body: opts.body || null, cb: cb, reply: null });
            mockTimer.start();
            return;
        }
        if (!auth.token) {
            cb(401, null, "Not signed in to Spotify.");
            return;
        }
        const retry = () => request(method, path, Object.assign({}, opts, { retried: true }), cb);
        if (!opts.retried && Date.now() / 1000 > (auth.token.expires_at || 0) - 30) {
            auth.refreshToken(retry, err => cb(401, null, err));
            return;
        }
        send(method, split.path, query, opts, cb, retry);
    }

    // Answers a queued mock request; false keeps it queued: `hang` means
    // "not yet" (asked again every tick), `delayMs` holds the reply that
    // long. A 401 is a refused refresh.
    function runMock(job) {
        const r = job.reply || Mock.handle(job.method, job.path, job.query, job.body);
        if (r.hang) {
            job.due = Date.now() + 20;
            return false;
        }
        if (!job.reply && r.delayMs > 0) {
            job.reply = r;
            job.due = Date.now() + r.delayMs;
            return false;
        }
        note(r.status, r.headers ? r.headers["Retry-After"] : "");
        if (r.status === 401)
            auth.expire("mock: " + JSON.stringify(r.body));
        job.cb(r.status, r.body, r.status >= 400 || r.status === 0 ? errorText(r.status, r.body) : "");
        return true;
    }

    function send(method, path, query, opts, cb, retry) {
        const params = Object.keys(query).map(k => encodeURIComponent(k) + "=" + encodeURIComponent(query[k])).join("&");
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let body = null;
            if (xhr.responseText) {
                try {
                    body = JSON.parse(xhr.responseText);
                } catch (e) {
                    body = null;
                }
            }
            const status = xhr.status;
            if (status === 401 && !opts.retried) {
                auth.refreshToken(retry, err => cb(401, body, err));
                return;
            }
            note(status, status === 429 ? xhr.getResponseHeader("Retry-After") : "");
            cb(status, body, status >= 200 && status < 300 ? "" : errorText(status, body));
        };
        xhr.open(method, base + path + (params ? "?" + params : ""));
        xhr.setRequestHeader("Authorization", "Bearer " + auth.token.access_token);
        if (opts.body) {
            xhr.setRequestHeader("Content-Type", "application/json");
            xhr.send(JSON.stringify(opts.body));
        } else {
            xhr.send();
        }
    }

    // Harness hook: switch the mock account situation. A new situation starts
    // with the network back, no backoff left from the last one, and Premium
    // until a command answers otherwise. Queued requests stay: their callers
    // wait on them, and they answer from the new situation.
    function setMockScenario(name) {
        Mock.setScenario(name);
        backoffTimer.stop();
        backoffUntil = 0;
        _offlineStep = 0;
        rateLimited = false;
        online = true;
        auth.setPremium(true);
    }

    Timer {
        id: backoffTimer

        onTriggered: {
            api.rateLimited = false;
            api.backoffEnded();
        }
    }

    Timer {
        id: mockTimer

        interval: 20
        repeat: true
        onTriggered: {
            const due = [];
            const later = [];
            for (const job of api._mockQueue)
                (job.due <= Date.now() ? due : later).push(job);
            api._mockQueue = later;
            const held = due.filter(job => !api.runMock(job));
            api._mockQueue = api._mockQueue.concat(held);
            if (api._mockQueue.length === 0)
                stop();
        }
    }
}
