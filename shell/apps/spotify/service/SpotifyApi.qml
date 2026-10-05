// Spotify Web API transport: authorized XMLHttpRequest calls with token refresh, rate-limit backoff and the mock backend.
import QtQuick
import Quickshell
import "../dev/mock-backend.js" as Mock

// Calls api.spotify.com with XMLHttpRequest, or dev/mock-backend.js when
// `mock` is on. Only endpoints still open to Development Mode apps after
// the February 2026 changes are used.
Scope {
    id: api

    required property SpotifyAuth auth
    required property bool mock
    // In mock mode: how long a GET takes, to see loading states.
    property int mockLatency: 160
    // No polling before this time (ms): Spotify asked to back off (429).
    property real backoffUntil: 0

    property var _mockQueue: []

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
            return "Spotify is unreachable. Check the connection.";
        if (e && e.reason === "PREMIUM_REQUIRED")
            return "Playback control needs Spotify Premium.";
        if (e && e.reason === "NO_ACTIVE_DEVICE")
            return "No Spotify device is playing.";
        if (status === 429)
            return "Spotify is rate limiting Isla. Try again in a moment.";
        if (e && e.message)
            return "Spotify: " + e.message;
        return "Spotify answered " + status + ".";
    }

    // cb(status, body, errorMessage). `path` may be a full API URL (paging).
    function request(method, path, opts, cb) {
        opts = opts || {};
        cb = cb || function () {};
        const split = splitUrl(path);
        const query = Object.assign({}, split.query, opts.query || {});

        if (mock) {
            _mockQueue.push({
                due: Date.now() + (method === "GET" ? mockLatency : 60),
                run: () => {
                    const r = Mock.handle(method, split.path, query, opts.body || null);
                    cb(r.status, r.body, r.status >= 400 ? errorText(r.status, r.body) : "");
                }
            });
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
            if (status === 429) {
                const after = parseInt(xhr.getResponseHeader("Retry-After") || "5");
                api.backoffUntil = Date.now() + Math.max(1, after) * 1000;
            }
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

    // Harness hook: switch the mock account situation.
    function setMockScenario(name) {
        Mock.setScenario(name);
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
            if (later.length === 0)
                stop();
            due.forEach(job => job.run());
        }
    }
}
