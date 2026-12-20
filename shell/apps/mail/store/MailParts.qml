// The parts behind MailStore: the isla-mail helper and the account, list, reader, act and send controllers it feeds.
import QtQuick
import Quickshell
import qs.services.core

// `store` is the MailStore singleton the parts read the current account
// from and report to. Events from the helper route here: accounts and
// unread counts to the accounts part, a burst of changes to one `sync`.
Scope {
    id: root

    required property var store

    readonly property alias helper: helper
    readonly property alias acc: acc
    readonly property alias list: list
    readonly property alias reader: reader
    readonly property alias acts: acts
    readonly property alias out: out

    // sync() asked for the list too since the timer last ran.
    property bool syncList: false

    // The current account's boxes again, and with `withList` the open list
    // and thread, quietly: a burst of events (a new mail brings `changed`
    // and `unread`, an act its reply and `unread`) makes one request each.
    function sync(withList) {
        syncList = syncList || withList;
        syncTimer.restart();
    }

    function sendNotify() {
        if (!helper.available)
            return;
        const n = store.notifySettings;
        helper.request("notify", {
            mode: n.mode,
            rules: n.rules
        }, null);
    }

    // Dev only (fake helper): a raw request, cb(ok, result | { error }).
    function devRequest(cmd, args, cb) {
        if (!store.fake)
            return cb && cb(false, {
                error: "notFake"
            });
        helper.request(cmd, args || {}, (ok, r, message) => cb && cb(ok, ok ? r : {
                error: r,
                message: message
            }));
    }

    function handle(m) {
        if (m.event === "accounts")
            acc.adopt(m.accounts);
        else if (m.event === "newMail")
            store.arrived(m.account, m.message);
        else if (m.event === "unread") {
            acc.unread(m);
            if (m.account === store.account)
                sync(false);
        } else if (m.event === "changed" && m.account === store.account)
            sync(true);
    }

    Timer {
        id: syncTimer

        interval: 150
        onTriggered: {
            acc.loadBoxes();
            if (root.syncList) {
                list.fetch(true);
                reader.refresh();
            }
            root.syncList = false;
        }
    }

    CoreProcess {
        id: helper

        binary: Quickshell.env("ISLA_MAIL_BIN") || "isla-mail"
        name: "isla-mail"
        onEvent: m => {
            if (m.event !== "ready")
                return root.handle(m);
            root.store.fake = !!m.fake;
            helper.markReady();
            root.sendNotify();
            acc.load();
        }
        onStopped: {
            acc.clear();
            list.clear();
            reader.close();
        }
    }

    MailAccounts {
        id: acc

        core: helper
        store: root.store
    }

    MailList {
        id: list

        core: helper
        store: root.store
        hidden: acts.hidden
    }

    MailReader {
        id: reader

        core: helper
        store: root.store
        acts: acts
    }

    MailActs {
        id: acts

        core: helper
        store: root.store
        list: list
        reader: reader
        accounts: acc
    }

    MailOut {
        id: out

        core: helper
        store: root.store
    }
}
