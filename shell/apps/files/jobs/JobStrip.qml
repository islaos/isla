pragma ComponentBehavior: Bound

// Running file jobs (copy, move, trash, extract, copy to Google Drive...) with progress and cancel, at the Desk's foot.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui
import "../core/drive-words.js" as Words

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
    function fileCount(job) {
        return job.totalFiles > 0 ? job.totalFiles + (job.totalFiles === 1 ? " file" : " files") : "";
    }

    // Where a running job is: "2 of 5 files", the current file's name, or "".
    function position(job, files) {
        return job.totalFiles > 1 ? " " + Math.min(job.files + 1, job.totalFiles) + " of " + files : (job.current ? " " + Files.baseName(job.current) : "");
    }

    // The path `verb` names for `job` (an error may name one too), or
    // null when it names none.
    function named(job) {
        if (job.state === "failed")
            return job.current || "";
        if (job.state === "done" || job.state === "cancelled" || job.state === "conflict" || job.totalFiles > 1)
            return null;
        return job.current || null;
    }

    // " to Pessoal" for a copy to Google Drive, else "".
    function destination(job) {
        return job.kind === "driveCopy" ? " to " + (Files.drive.copyLabel(job.job) || "Google Drive") : "";
    }

    function failure(job) {
        return job.kind === "driveCopy" ? Words.error(job.error, Files.drive.copyLabel(job.job) || "Google Drive") : job.error;
    }

    function verb(job) {
        const running = {
            "copy": "Copying",
            "move": "Moving",
            "trash": "Moving to Trash",
            "delete": "Deleting",
            "restore": "Restoring",
            "emptyTrash": "Emptying Trash",
            "extract": "Extracting",
            "compress": "Compressing",
            "driveCopy": "Copying"
        };
        const finished = {
            "copy": "Copied",
            "move": "Moved",
            "trash": "Moved to Trash",
            "delete": "Deleted",
            "restore": "Restored",
            "emptyTrash": "Emptied Trash",
            "extract": "Extracted",
            "compress": "Compressed",
            "driveCopy": "Copied"
        };
        const files = strip.fileCount(job);
        const to = strip.destination(job);
        switch (job.state) {
        case "done":
            return (finished[job.kind] || "Done") + (files && job.kind !== "emptyTrash" ? " " + files : "") + to;
        case "failed":
            return (running[job.kind] || "Job") + to + " failed: " + strip.failure(job);
        case "cancelled":
            return (running[job.kind] || "Job") + to + " cancelled";
        case "conflict":
            return (running[job.kind] || "Working") + ": waiting for an answer";
        default:
            return (running[job.kind] || "Working") + strip.position(job, files) + to;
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
