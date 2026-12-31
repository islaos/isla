// Spotify Web API transport: authorized XMLHttpRequest calls with token refresh, network and rate-limit state, and the mock backend.
import QtQuick
import Quickshell
import "library/writes.js" as Writes
import "api-transport.js" as Transport
import qs.apps.spotify.service.auth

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

    function errorText(status, body) {
        return Transport.errorText(status, body, (backoffUntil - Date.now()) / 1000);
    }

    function errorGlyph(status, body) {
        return Transport.errorGlyph(status, body);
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
        const split = Transport.splitUrl(base, path);
        const query = Object.assign({}, split.query, opts.query || {});
        const stale = opts.retried ? [] : Writes.staleKeys(method, split.path, query);
        if (stale.length > 0) {
            const done = cb;
            cb = (status, body, err) => {
                if (status >= 200 && status < 300)
                    api.lastWrite = {
                        serial: api.lastWrite.serial + 1,
                        keys: stale,
                        uris: String(query.uris || "").split(",").filter(u => u),
                        removed: method === "DELETE" // i18n: not text
                    };
                done(status, body, err);
            };
        }

        if (!auth.enabled) {
            cb(401, null, qsTrId("spotify.spotifyApi.spotifyIsOffInIsland"));
            return;
        }
        if (mock) {
            mockRunner.push({
                // i18n: not text
                due: Date.now() + (method === "GET" ? mockLatency : 60),
                method: method,
                path: split.path,
                query: query,
                body: opts.body || null,
                cb: cb,
                reply: null
            });
            return;
        }
        if (!auth.token) {
            cb(401, null, qsTrId("spotify.spotifyApi.notSignedInToSpotify"));
            return;
        }
        const retry = () => request(method, path, Object.assign({}, opts, {
                retried: true
            }), cb);
        if (!opts.retried && Date.now() / 1000 > (auth.token.expires_at || 0) - 30) {
            auth.refreshToken(retry, err => cb(401, null, err));
            return;
        }
        send(method, split.path, query, opts, cb, retry);
    }

    function send(method, path, query, opts, cb, retry) {
        Transport.xhrSend(base, {
            method: method,
            path: path,
            query: query,
            body: opts.body
        }, auth.token.access_token, (status, body, retryAfter) => {
            if (status === 401 && !opts.retried) {
                auth.refreshToken(retry, err => cb(401, body, err));
                return;
            }
            note(status, retryAfter);
            cb(status, body, status >= 200 && status < 300 ? "" : errorText(status, body));
        });
    }

    // Harness hook: switch the mock account situation. A new situation starts
    // with the network back, no backoff left from the last one, and Premium
    // until a command answers otherwise. Queued requests stay: their callers
    // wait on them, and they answer from the new situation.
    function setMockScenario(name) {
        mockRunner.setScenario(name);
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

    MockRunner {
        id: mockRunner

        api: api
    }
}
