// Mock backend queue: answers Spotify API calls from dev/mock-backend.js after a delay, in mock mode.
import QtQuick
import Quickshell
import "../dev/mock-backend.js" as Mock

Scope {
    id: root

    required property var api

    property var _queue: []

    function push(job) {
        _queue.push(job);
        mockTimer.start();
    }

    function setScenario(name) {
        Mock.setScenario(name);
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
        api.note(r.status, r.headers ? r.headers["Retry-After"] : ""); // i18n: not text
        if (r.status === 401)
            api.auth.expire("mock: " + JSON.stringify(r.body)); // i18n: not text
        job.cb(r.status, r.body, r.status >= 400 || r.status === 0 ? api.errorText(r.status, r.body) : "");
        return true;
    }

    Timer {
        id: mockTimer

        interval: 20
        repeat: true
        onTriggered: {
            const due = [];
            const later = [];
            for (const job of root._queue)
                (job.due <= Date.now() ? due : later).push(job);
            root._queue = later;
            const held = due.filter(job => !root.runMock(job));
            root._queue = root._queue.concat(held);
            if (root._queue.length === 0)
                stop();
        }
    }
}
