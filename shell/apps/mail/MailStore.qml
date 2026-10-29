pragma Singleton

// Mail's data service: runs isla-mail, keeps the accounts, the listed box, the open thread and the watched unread, and acts, sends and saves through it.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.demo
import qs.services.state
import qs.apps.mail.store
import "store/disguise.js" as Disguise

// Every Mail view reads and acts through this singleton (the contract in
// docs/mail/README.md); the helper speaks packages/isla-mail/PROTOCOL.md. What
// the views read is disguised in demo mode (store/disguise.js); the raw
// data stays in the parts below and ids never change.
Singleton {
    id: root

    readonly property bool available: helper.available
    property bool fake: false
    readonly property var accounts: Demo.active ? Disguise.accounts(acc.accounts) : acc.accounts
    // The account the app shows; persisted as IslaState.saved.mailAccount.
    // Set it to switch: its boxes load and its Inbox (Primary) lists.
    property string account: ""
    readonly property var boxes: Demo.active ? Disguise.boxes(acc.boxes) : acc.boxes
    readonly property var categories: acc.categories
    readonly property var view: list.view
    readonly property var threads: Demo.active ? Disguise.threads(list.threads) : list.threads
    readonly property bool loading: list.loading
    readonly property bool cached: list.cached
    readonly property bool more: list.more
    readonly property string error: list.error
    readonly property var thread: Demo.active && reader.thread ? Disguise.open(reader.thread) : reader.thread
    readonly property bool threadLoading: reader.loading
    readonly property int watchedUnread: acc.watchedUnread
    readonly property var notifySettings: IslaState.saved.mailNotify
    // sync() asked for the list too since the timer last ran.
    property bool syncList: false

    signal toast(string text, var undo)
    signal sent
    // A new message passed the notification settings (MailNotices).
    signal arrived(string accountId, var message)

    function start() {
        helper.wanted = true;
    }
    function show(box, category, query) {
        list.show(box, category, query);
    }
    function loadMore() {
        list.loadMore();
    }
    function open(threadId) {
        reader.open(threadId);
    }
    function close() {
        reader.close();
    }
    // `label` names the label of "label" and "unlabel".
    function act(op, threadIds, label) {
        acts.act(op, threadIds, label ?? "");
    }
    // A banner's act on any account's thread, no toast.
    function actOn(accountId, op, threadIds) {
        acts.run(accountId, op, threadIds, "", false);
    }
    function showImages() {
        reader.showImages();
    }
    function send(draft, callback) {
        out.send(draft, callback);
    }
    function saveAttachment(messageId, index, callback) {
        out.saveAttachment(messageId, index, callback);
    }
    function openAttachment(messageId, index) {
        out.openAttachment(messageId, index);
    }
    function contacts(query, callback) {
        out.contacts(query, callback);
    }
    function refresh() {
        helper.request("refresh", {
            account: account
        }, null);
        sync(true);
    }
    function openAccounts() {
        helper.request("openPanel", account ? {
            account: account
        } : {}, null);
    }
    function openSettings(screen) {
        SettingsApp.open(screen || "", "mail");
    }

    // The current account's boxes and its Inbox (Primary) listed anew.
    function reload() {
        acc.loadBoxes();
        list.show("inbox", "primary", "");
    }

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
        const n = notifySettings;
        helper.request("notify", {
            mode: n.mode,
            rules: n.rules
        }, null);
    }

    // Dev only (fake helper): a raw request, cb(ok, result | { error }).
    function devRequest(cmd, args, cb) {
        if (!fake)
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
            arrived(m.account, m.message);
        else if (m.event === "unread") {
            acc.unread(m);
            if (m.account === account)
                sync(false);
        } else if (m.event === "changed" && m.account === account)
            sync(true);
    }

    onAccountChanged: {
        if (account !== "")
            IslaState.setIslandPref("mailAccount", account);
        reader.close();
        reload();
    }
    onNotifySettingsChanged: sendNotify()
    onWatchedUnreadChanged: IslaState.mailUnread = watchedUnread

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
            root.fake = !!m.fake;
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
        store: root
    }

    MailList {
        id: list

        core: helper
        store: root
        hidden: acts.hidden
    }

    MailReader {
        id: reader

        core: helper
        store: root
        acts: acts
    }

    MailActs {
        id: acts

        core: helper
        store: root
        list: list
        reader: reader
        accounts: acc
    }

    MailOut {
        id: out

        core: helper
        store: root
    }
}
