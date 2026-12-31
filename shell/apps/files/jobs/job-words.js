// What a file job is doing, and what it did, by its kind.
.pragma library

// "Copying", or `other` for a kind with no word of its own.
function running(kind, other) {
    const words = {
        copy: qsTrId("files.jobWords.copying"),
        move: qsTrId("files.jobWords.moving"),
        trash: qsTrId("files.jobWords.movingToTrash"),
        delete: qsTrId("files.jobWords.deleting"),
        restore: qsTrId("files.jobWords.restoring"),
        emptyTrash: qsTrId("files.jobWords.emptyingTrash"),
        extract: qsTrId("files.jobWords.extracting"),
        compress: qsTrId("files.jobWords.compressing"),
        driveCopy: qsTrId("files.jobWords.copying"),
    };
    return words[kind] || other;
}

// "Copied 3 files", or "Copied" when the job counts none.
function finished(kind, files) {
    return files > 0 ? counted(kind, files) : plain(kind);
}

function plain(kind) {
    const words = {
        copy: qsTrId("files.jobWords.copied"),
        move: qsTrId("files.jobWords.moved"),
        trash: qsTrId("files.jobWords.movedToTrash"),
        delete: qsTrId("files.jobWords.deleted"),
        restore: qsTrId("files.jobWords.restored"),
        emptyTrash: qsTrId("files.jobWords.emptiedTrash"),
        extract: qsTrId("files.jobWords.extracted"),
        compress: qsTrId("files.jobWords.compressed"),
        driveCopy: qsTrId("files.jobWords.copied"),
    };
    return words[kind] || qsTrId("files.jobWords.done");
}

// Emptying the Trash says no count.
function counted(kind, files) {
    const words = {
        copy: qsTrId("files.jobWords.copiedNFileS", files),
        move: qsTrId("files.jobWords.movedNFileS", files),
        trash: qsTrId("files.jobWords.movedToTrashNFile", files),
        delete: qsTrId("files.jobWords.deletedNFileS", files),
        restore: qsTrId("files.jobWords.restoredNFileS", files),
        emptyTrash: qsTrId("files.jobWords.emptiedTrash"),
        extract: qsTrId("files.jobWords.extractedNFileS", files),
        compress: qsTrId("files.jobWords.compressedNFileS", files),
        driveCopy: qsTrId("files.jobWords.copiedNFileS", files),
    };
    return words[kind] || qsTrId("files.jobWords.doneNFileS", files);
}
