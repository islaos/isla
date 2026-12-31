pragma Singleton

// The greeter's accounts: who can sign in, who is shown, and who signed in last (kept in the greeter's cache, so the next boot starts on them).
import QtQuick
import Quickshell
import Quickshell.Io
import "accounts.js" as Accounts

// /etc/passwd is read with FileView (no AccountsService: the `greeter`
// user has no session bus). ISLA_GREETER_USER forces one account (the
// live ISO, the sandbox); ISLA_GREETER_PASSWD and ISLA_GREETER_CACHE move
// the two files for the sandbox. `picking` is the account list on the card.
Singleton {
    id: root

    readonly property string forced: Quickshell.env("ISLA_GREETER_USER") ?? "" // i18n: not text
    readonly property string cachePath: (Quickshell.env("ISLA_GREETER_CACHE") || "/var/cache/isla-greeter") + "/last-user" // i18n: not text
    property var people: Accounts.parse(passwd.text())
    property string last: ""
    property string chosen: ""
    property bool picking: false
    readonly property string current: chosen !== "" ? chosen : Accounts.pick(people, forced, last)
    readonly property var person: people.find(p => p.id === current) ?? {
        id: current,
        name: Accounts.display(current, ""),
        handle: current
    }
    readonly property bool many: people.length > 1 && forced === ""

    function choose(id) {
        picking = false;
        if (id !== current)
            chosen = id;
    }

    function remember() {
        if (current !== last)
            store.setText(current + "\n");
    }

    FileView {
        id: passwd

        path: Quickshell.env("ISLA_GREETER_PASSWD") || "/etc/passwd" // i18n: not text
        blockLoading: true
        watchChanges: false
    }

    FileView {
        id: store

        path: root.cachePath
        blockLoading: true
        printErrors: false
        watchChanges: false
        onLoaded: root.last = text().trim()
        // i18n: not text
        onSaveFailed: error => console.warn("isla-greeter: could not remember the user:", error)
    }
}
