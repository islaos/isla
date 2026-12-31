// The titles of ConnectSheet's head for each phase.
.pragma library

// The head's title for `phase`, with the account's `name`.
function title(phase, name) {
    return {
        name: qsTr("Connect Google account"),
        waiting: qsTr("Continue in your browser"),
        done: qsTr("%1 is connected").arg(name),
        failed: qsTr("Could not connect %1").arg(name),
    }[phase];
}

// The head's line under the title.
function sub(phase, again, name) {
    return phase === "name"
        ? qsTr("Google Drive in Isla Files")
        : (again ? qsTr("Reconnecting %1") : qsTr("Connecting %1")).arg(name);
}
