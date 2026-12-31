// LRCLIB transport: one GET with a 15 s stall guard, Retry-After back-off on 429 and 503, and the mock answers.
import QtQuick
import Quickshell
import "../../dev/mock/lyrics.js" as MockLyrics

Scope {
    id: root

    required property bool mock
    required property string base
    required property string userAgent
    // The job in flight: answers for any other job are dropped.
    property var current: null
    // No request before this time (ms): LRCLIB asked to back off (429, 503).
    property real resumeAt: 0

    // cb(status, body); a 429 or 503 waits Retry-After and asks again.
    function request(job, path, query, cb) {
        if (mock) {
            mockRequest(job, path, query, cb);
            return;
        }
        const params = Object.keys(query).map(k => encodeURIComponent(k) + "=" + encodeURIComponent(query[k])).join("&");
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE || root.current !== job)
                return;
            if (xhr.status === 429 || xhr.status === 503) {
                root.backOff(parseInt(xhr.getResponseHeader("Retry-After") || "10"), () => root.request(job, path, query, cb)); // i18n: not text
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
        xhr.open("GET", base + path + "?" + params); // i18n: not text
        xhr.setRequestHeader("User-Agent", userAgent); // i18n: not text
        xhr.send();
        // A stalled connection reads as offline after 15 s (abort ends as status 0).
        guard.xhr = xhr;
        guard.restart();
    }

    function backOff(seconds, again) {
        const ms = Math.max(1, isNaN(seconds) ? 10 : seconds) * 1000;
        resumeAt = Date.now() + ms;
        retryLater.again = again;
        retryLater.interval = ms;
        retryLater.restart();
    }

    function mockRequest(job, path, query, cb) {
        const answer = MockLyrics.handle(path, query);
        if (answer === null)
            return;
        mockReply.pending = {
            job: job,
            run: () => cb(answer.status, answer.body)
        };
        mockReply.restart();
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
            root.resumeAt = 0;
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
            if (p && root.current === p.job)
                p.run();
        }
    }
}
