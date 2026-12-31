pragma ComponentBehavior: Bound

// Running file jobs (copy, move, trash, extract, copy to Google Drive...) with progress and cancel, at the Desk's foot.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui
import "../core/drive-words.js" as Words
import "job-words.js" as JobWords
import "../../../services/i18n/fill.js" as Fill

// Copy, move, trash, delete, extract and compress jobs from `Files.jobs`:
// one line each with what is happening, a progress bar and a cancel
// button. Finished jobs linger for a moment (Files sweeps them) showing
// done or the error. In demo mode a line that names a file (the one being
// worked on, an error) blurs outside ~/Demo.
Column {
    id: strip

    readonly property var jobs: {
        const list = [];
        for (const id in Files.jobs)
            list.push(Files.jobs[id]);
        return list.sort((a, b) => a.job - b.job);
    }

    // "3 files", "1 file", or "" when the job has no file count.
    function position(job, verb) {
        if (job.totalFiles > 1)
            return Fill.fill(qsTrId("files.jobStrip.ofNFileS", job.totalFiles), [verb, Math.min(job.files + 1, job.totalFiles)]);
        return job.current ? verb + " " + Files.baseName(job.current) : verb;
    }

    function named(job) {
        if (job.state === "failed")
            return job.current || "";
        if (job.state === "done" || job.state === "cancelled" || job.state === "conflict" || job.totalFiles > 1)
            return null;
        return job.current || null;
    }

    // " to Pessoal" for a copy to Google Drive, else "".
    function destination(job, words) {
        return job.kind === "driveCopy" ? Fill.fill(qsTrId("files.jobStrip.to"), [words, Files.drive.copyLabel(job.job) || "Google Drive"]) : words; // i18n: not text
    }

    function failure(job) {
        return job.kind === "driveCopy" ? Words.error(job.error, Files.drive.copyLabel(job.job) || "Google Drive") : job.error; // i18n: not text
    }

    function verb(job) {
        const kind = job.kind;
        switch (job.state) {
        case "done":
            return strip.destination(job, JobWords.finished(kind, job.totalFiles));
        case "failed":
            return Fill.fill(qsTrId("files.jobStrip.failed"), [strip.destination(job, JobWords.running(kind, qsTrId("files.jobStrip.job"))), strip.failure(job)]);
        case "cancelled":
            return qsTrId("files.jobStrip.cancelled").arg(strip.destination(job, JobWords.running(kind, qsTrId("files.jobStrip.job"))));
        case "conflict":
            return qsTrId("files.jobStrip.waitingForAnAnswer").arg(JobWords.running(kind, qsTrId("files.jobStrip.working")));
        default:
            return strip.destination(job, strip.position(job, JobWords.running(kind, qsTrId("files.jobStrip.working"))));
        }
    }

    function fraction(job) {
        if (job.state === "done")
            return 1;
        if (job.totalBytes > 0)
            return job.bytes / job.totalBytes;
        if (job.totalFiles > 0)
            return job.files / job.totalFiles;
        return 0;
    }

    spacing: 2
    visible: jobs.length > 0

    Repeater {
        model: strip.jobs

        JobLine {
            required property var modelData

            width: strip.width
            host: strip
            job: modelData
        }
    }
}
