// LRCLIB lookups one at a time: /api/get, then /api/search within 2 s, honoring Retry-After; mock mode answers from dev/mock/lyrics.js.
import QtQuick
import Quickshell
import "../../dev/mock/lyrics.js" as MockLyrics

// lookup(track, urgent, cb) queues a lookup for a normalized Spotify track
// and calls cb({ kind, record }) once: kind "hit" (record set), "miss"
// (LRCLIB has nothing within 2 s) or "offline" (network error, or an error
// status). Jobs for a track already queued share its request; urgent jobs
// (the playing track) jump ahead of prefetches.
Scope {
    id: client

    required property bool mock
    // In mock mode: ok | offline | hang (see dev/mock/lyrics.js).
    property string mockMode: "ok"

    readonly property string base: "https://lrclib.net"
    readonly property string userAgent: "Isla (https://isla.aly.engineer)"

    property var _jobs: []
    property var _current: null
    // No request before this time (ms): LRCLIB asked to back off (429, 503).
    property real _resumeAt: 0

    function lookup(track, urgent, cb) {
        const queued = _jobs.find(j => j.id === track.id);
        if (_current && _current.id === track.id) {
            _current.waiters.push(cb);
            return;
        }
        if (queued) {
            queued.waiters.push(cb);
            if (urgent)
                _jobs = [queued].concat(_jobs.filter(j => j !== queued));
            return;
        }
        const job = { id: track.id, track: track, waiters: [cb] };
        _jobs = urgent ? [job].concat(_jobs) : _jobs.concat([job]);
        pump();
    }

    // Drops every queued and pending job (mock mode switches, tests).
    function reset() {
        _jobs = [];
        _current = null;
        _resumeAt = 0;
    }

    function setMockMode(next) {
        mockMode = next;
        MockLyrics.setMode(next);
        reset();
    }

    function pump() {
        if (_current || _jobs.length === 0)
            return;
        const wait = _resumeAt - Date.now();
        if (wait > 0) {
            resume.interval = wait;
            resume.restart();
            return;
        }
        _current = _jobs[0];
        _jobs = _jobs.slice(1);
        getRecord(_current);
    }

    function finish(job, result) {
        if (_current !== job)
            return;
        _current = null;
        job.waiters.forEach(cb => cb(result));
        pump();
    }

    function firstArtist(track) {
        if (track.artistNames && track.artistNames.length > 0)
            return track.artistNames[0];
        return String(track.artists || "").split(", ")[0];
    }

    function getRecord(job) {
        const t = job.track;
        const query = {
            track_name: t.title,
            artist_name: firstArtist(t),
            album_name: t.album || "",
            duration: Math.round((t.durationMs || 0) / 1000)
        };
        request(job, "/api/get", query, (status, body) => {
            if (status === 200 && body)
                client.finish(job, { kind: "hit", record: body });
            else if (status === 404)
                client.searchRecord(job);
            else
                client.finish(job, { kind: "offline", record: null });
        });
    }

    function searchRecord(job) {
        const t = job.track;
        const query = { track_name: t.title, artist_name: firstArtist(t) };
        request(job, "/api/search", query, (status, body) => {
            if (status !== 200) {
                client.finish(job, { kind: "offline", record: null });
                return;
            }
            const match = client.pickMatch(body, Math.round((t.durationMs || 0) / 1000));
            client.finish(job, match ? { kind: "hit", record: match } : { kind: "miss", record: null });
        });
    }

    // The search result whose duration is within 2 s of the track's, or null.
    function pickMatch(results, durationSec) {
        if (!Array.isArray(results))
            return null;
        let best = null;
        for (const r of results) {
            const off = Math.abs((r.duration || 0) - durationSec);
            if (off <= 2 && (best === null || off < Math.abs(best.duration - durationSec)))
                best = r;
        }
        return best;
    }

    // cb(status, body); a 429 or 503 waits Retry-After and asks again.
    function request(job, path, query, cb) {
        if (mock) {
            mockRequest(job, path, query, cb);
            return;
        }
        const params = Object.keys(query).map(k => encodeURIComponent(k) + "=" + encodeURIComponent(query[k])).join("&");
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE || client._current !== job)
                return;
            if (xhr.status === 429 || xhr.status === 503) {
                client.backOff(parseInt(xhr.getResponseHeader("Retry-After") || "10"), () => client.request(job, path, query, cb));
                return;
            }
            let body = null;
            try {
                body = xhr.responseText ? JSON.parse(xhr.responseText) : null;
            } catch (e) {
                body = null;
            }
            cb(xhr.status, body);
        };
        xhr.open("GET", base + path + "?" + params);
        xhr.setRequestHeader("User-Agent", userAgent);
        xhr.send();
        // A stalled connection reads as offline after 15 s (abort ends as status 0).
        guard.xhr = xhr;
        guard.restart();
    }

    function backOff(seconds, again) {
        const ms = Math.max(1, isNaN(seconds) ? 10 : seconds) * 1000;
        _resumeAt = Date.now() + ms;
        retryLater.again = again;
        retryLater.interval = ms;
        retryLater.restart();
    }

    function mockRequest(job, path, query, cb) {
        const answer = MockLyrics.handle(path, query);
        if (answer === null)
            return;
        mockReply.pending = { job: job, run: () => cb(answer.status, answer.body) };
        mockReply.restart();
    }

    Timer {
        id: resume

        onTriggered: client.pump()
    }

    Timer {
        id: guard

        property var xhr: null

        interval: 15000
        onTriggered: {
            if (xhr && xhr.readyState !== XMLHttpRequest.DONE)
                xhr.abort();
            xhr = null;
        }
    }

    Timer {
        id: retryLater

        property var again: null

        onTriggered: {
            client._resumeAt = 0;
            if (again)
                again();
        }
    }

    // In mock mode a request takes as long as a mock Spotify GET.
    Timer {
        id: mockReply

        property var pending: null

        interval: 160
        onTriggered: {
            const p = pending;
            pending = null;
            if (p && client._current === p.job)
                p.run();
        }
    }
}
