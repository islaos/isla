// The titles of ConnectSheet's head for each phase.
.pragma library

// The head's title for `phase`, with the account's `name`.
function title(phase, name) {
    return ({
            "name": "Connect Google account",
            "waiting": "Continue in your browser",
            "done": name + " is connected",
            "failed": "Could not connect " + name
        })[phase];
}

// The head's line under the title.
function sub(phase, again, name) {
    return phase === "name" ? "Google Drive in Isla Files" : (again ? "Reconnecting " : "Connecting ") + name;
}
