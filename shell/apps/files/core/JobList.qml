// Running and recently finished core jobs by id, swept a moment after they end.

import QtQuick
import Quickshell

// The jobs the progress strip shows: each `job` event replaces its entry;
// finished ones stay for 2.5 s after the last one ends, then go.
Scope {
    id: list

    property var jobs: ({})

    // A `job` event.
    function update(message) {
        const next = Object.assign({}, jobs);
        next[message.job] = message;
        jobs = next;
        if (message.state === "done" || message.state === "failed" || message.state === "cancelled")
            jobSweep.restart();
    }

    Timer {
        id: jobSweep

        interval: 2500
        onTriggered: {
            const next = {};
            for (const id in list.jobs) {
                const job = list.jobs[id];
                if (job.state === "running" || job.state === "conflict")
                    next[id] = job;
            }
            list.jobs = next;
        }
    }
}
