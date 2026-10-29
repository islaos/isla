// Mail's accounts: the GOA list, which one the app shows, its boxes and categories, and the watched unread of each.
import QtQuick
import qs.services.state
import "texts.js" as Texts

// adopt() takes the helper's account list (its `accounts` reply and
// event) and keeps MailStore.account on one of them: the current one, the
// saved one, else the first that works. `watched` is each account's
// unread count matching the notification settings (the `unread` event);
// their sum is the Home button's badge.
QtObject {
    id: acc

    required property var core
    required property var store

    property var accounts: []
    property var boxes: []
    property var categories: ({})
    property var watched: ({})
    // The current account's boxes and list were asked for since the start.
    property bool loaded: false
    // Only accounts that read mail and work count (an account turned off
    // or needing sign in drops out at once); `watched` keeps every count
    // reported, as they may come before the account list.
    readonly property int watchedUnread: accounts.filter(a => a.mailEnabled && a.state === "ok").reduce((sum, a) => sum + (watched[a.id] ?? 0), 0)

    function clear() {
        accounts = [];
        boxes = [];
        categories = {};
        watched = {};
        loaded = false;
    }

    function load() {
        core.request("accounts", {}, (ok, r) => {
            if (ok)
                adopt(r);
        });
    }

    // The account to show from `list`: the saved one, else the first one
    // that works, else the first.
    function pick(list) {
        const saved = IslaState.saved.mailAccount;
        const ok = list.find(a => a.state === "ok");
        if (list.some(a => a.id === saved))
            return saved;
        return ok ? ok.id : (list.length ? list[0].id : "");
    }

    function adopt(list) {
        accounts = list;
        const ids = list.map(a => a.id);
        const next = ids.includes(store.account) ? store.account : pick(list);
        if (next !== store.account) {
            loaded = true;
            store.account = next;
        } else if (!loaded && next !== "") {
            loaded = true;
            store.reload();
        }
    }

    function loadBoxes() {
        const account = store.account;
        if (account === "") {
            boxes = [];
            categories = {};
            return;
        }
        core.request("boxes", {
            account: account
        }, (ok, r) => {
            if (!ok || account !== store.account)
                return;
            boxes = Texts.boxes(r.boxes);
            categories = r.categories || {};
        });
    }

    function unread(m) {
        if (watched[m.account] === m.watched)
            return;
        const next = Object.assign({}, watched);
        next[m.account] = m.watched;
        watched = next;
    }
}
