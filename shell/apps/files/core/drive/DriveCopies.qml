// One time copies of local files into a Drive folder, and the jobs that run them.
import QtQuick
import "../drive-words.js" as Words

// A `driveCopy` started through `copy` emits `copied` when it ends done.
DriveSignIn {
    id: copier

    // driveCopy jobs started here: id -> {dest, after}.
    property var copies: ({})

    signal copied(var job, string label)

    // Copies local `sources` once into the Drive folder `dest`; `then(job)`
    // runs when the job ends (or with a failed stand in if it never starts).
    function copy(sources, dest, then) {
        core.request("driveCopy", {
            "sources": sources,
            "dest": dest
        }, (ok, result) => {
            if (!ok) {
                if (then)
                    then({
                        "state": "failed",
                        "error": result
                    });
                return;
            }
            const next = Object.assign({}, copier.copies);
            next[result.job] = {
                "dest": dest,
                "after": then || null
            };
            copier.copies = next;
        });
    }

    // The account a driveCopy job copies to, or "" when it is not known.
    function copyLabel(jobId) {
        const entry = copies[jobId];
        return entry ? labelOf(Words.remoteOf(entry.dest)) : "";
    }

    // A `job` event.
    function jobUpdate(message) {
        const entry = copies[message.job];
        if (!entry || message.state === "running")
            return;
        if (message.state === "done")
            copied(message, copyLabel(message.job));
        if (entry.after)
            entry.after(message);
    }
}
