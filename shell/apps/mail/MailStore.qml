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

    readonly property bool available: parts.helper.available
    property bool fake: false
    readonly property var accounts: Demo.active ? Disguise.accounts(parts.acc.accounts) : parts.acc.accounts
    // The account the app shows; persisted as IslaState.saved.mailAccount.
    // Set it to switch: its boxes load and its Inbox (Primary) lists.
    property string account: ""
    readonly property var boxes: Demo.active ? Disguise.boxes(parts.acc.boxes) : parts.acc.boxes
    readonly property var categories: parts.acc.categories
    readonly property var view: parts.list.view
    readonly property var threads: Demo.active ? Disguise.threads(parts.list.threads) : parts.list.threads
    readonly property bool loading: parts.list.loading
    readonly property bool cached: parts.list.cached
    readonly property bool more: parts.list.more
    readonly property string error: parts.list.error
    readonly property var thread: Demo.active && parts.reader.thread ? Disguise.open(parts.reader.thread) : parts.reader.thread
    readonly property bool threadLoading: parts.reader.loading
    readonly property int watchedUnread: parts.acc.watchedUnread
    readonly property var notifySettings: IslaState.saved.mailNotify

    signal toast(string text, var undo)
    signal sent
    // A new message passed the notification settings (MailNotices).
    signal arrived(string accountId, var message)

    function start() {
        parts.helper.wanted = Qt.binding(() => IslaState.appsEnabled.mail);
    }
    function show(box, category, query) {
        parts.list.show(box, category, query);
    }
    function loadMore() {
        parts.list.loadMore();
    }
    function open(threadId) {
        parts.reader.open(threadId);
    }
    function close() {
        parts.reader.close();
    }
    // `label` names the label of "label" and "unlabel".
    function act(op, threadIds, label) {
        parts.acts.act(op, threadIds, label ?? "");
    }
    // A banner's act on any account's thread, no toast.
    function actOn(accountId, op, threadIds) {
        parts.acts.run(accountId, op, threadIds, "", false);
    }
    function showImages() {
        parts.reader.showImages();
    }
    function send(draft, callback) {
        parts.out.send(draft, callback);
    }
    function saveAttachment(messageId, index, callback) {
        parts.out.saveAttachment(messageId, index, callback);
    }
    function openAttachment(messageId, index) {
        parts.out.openAttachment(messageId, index);
    }
    function contacts(query, callback) {
        parts.out.contacts(query, callback);
    }
    function refresh() {
        parts.helper.request("refresh", {
            account: account
        }, null);
        sync(true);
    }
    function openAccounts() {
        parts.helper.request("openPanel", account ? {
            account: account
        } : {}, null);
    }
    function openSettings(screen) {
        SettingsApp.open(screen || "", "mail");
    }

    // The current account's boxes and its Inbox (Primary) listed anew.
    function reload() {
        parts.acc.loadBoxes();
        parts.list.show("inbox", "primary", "");
    }

    // The current account's boxes again, and with `withList` the open list
    // and thread, quietly (MailParts.sync).
    function sync(withList) {
        parts.sync(withList);
    }

    // Dev only (fake helper): a raw request, cb(ok, result | { error }).
    function devRequest(cmd, args, cb) {
        return parts.devRequest(cmd, args, cb);
    }

    onAccountChanged: {
        if (account !== "")
            IslaState.setIslandPref("mailAccount", account);
        parts.reader.close();
        reload();
    }
    onNotifySettingsChanged: parts.sendNotify()
    onWatchedUnreadChanged: IslaState.mailUnread = watchedUnread

    MailParts {
        id: parts

        store: root
    }
}
