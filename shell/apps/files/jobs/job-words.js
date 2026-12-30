// What a file job is doing, and what it did, by its kind.
.pragma library

// "Copying", or `other` for a kind with no word of its own.
function running(kind, other) {
    const words = {
        copy: qsTr("Copying"),
        move: qsTr("Moving"),
        trash: qsTr("Moving to Trash"),
        delete: qsTr("Deleting"),
        restore: qsTr("Restoring"),
        emptyTrash: qsTr("Emptying Trash"),
        extract: qsTr("Extracting"),
        compress: qsTr("Compressing"),
        driveCopy: qsTr("Copying"),
    };
    return words[kind] || other;
}

// "Copied 3 files", or "Copied" when the job counts none.
function finished(kind, files) {
    return files > 0 ? counted(kind, files) : plain(kind);
}

function plain(kind) {
    const words = {
        copy: qsTr("Copied"),
        move: qsTr("Moved"),
        trash: qsTr("Moved to Trash"),
        delete: qsTr("Deleted"),
        restore: qsTr("Restored"),
        emptyTrash: qsTr("Emptied Trash"),
        extract: qsTr("Extracted"),
        compress: qsTr("Compressed"),
        driveCopy: qsTr("Copied"),
    };
    return words[kind] || qsTr("Done");
}

// Emptying the Trash says no count.
function counted(kind, files) {
    const words = {
        copy: qsTr("Copied %n file(s)", "", files),
        move: qsTr("Moved %n file(s)", "", files),
        trash: qsTr("Moved to Trash %n file(s)", "", files),
        delete: qsTr("Deleted %n file(s)", "", files),
        restore: qsTr("Restored %n file(s)", "", files),
        emptyTrash: qsTr("Emptied Trash"),
        extract: qsTr("Extracted %n file(s)", "", files),
        compress: qsTr("Compressed %n file(s)", "", files),
        driveCopy: qsTr("Copied %n file(s)", "", files),
    };
    return words[kind] || qsTr("Done %n file(s)", "", files);
}
