// The titles of ConnectSheet's head for each phase.
.pragma library

// The head's title for `phase`, with the account's `name`.
function title(phase, name) {
    return {
        name: qsTrId("files.connectWords.connectGoogleAccount"),
        waiting: qsTrId("files.connectWords.continueInYourBrowser"),
        done: qsTrId("files.connectWords.isConnected").arg(name),
        failed: qsTrId("files.connectWords.couldNotConnect").arg(name),
    }[phase];
}

// The head's line under the title.
function sub(phase, again, name) {
    return phase === "name"
        ? qsTrId("files.connectWords.googleDriveInIslaFiles")
        : (again ? qsTrId("files.connectWords.reconnecting") : qsTrId("files.connectWords.connecting")).arg(name);
}
