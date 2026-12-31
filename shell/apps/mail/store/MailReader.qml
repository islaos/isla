// Mail's open thread: loads it for the reader, marks it read once it shows, reloads it with remote images or after a server change.
import QtQuick
import "texts.js" as Texts

// `thread` is the helper's {thread, messages} (oldest first) or null.
// The helper never marks read itself: open() does, through the acts,
// once the thread loaded (an optimistic `read`, no toast, no reload).
// A quiet reload (a `changed` event) never empties `thread` and keeps
// the messages whose bodies did not change as they were, only their
// flags taken from the reply (merge()), so the view reloads no body.
// Replies to a thread no longer open are dropped (`gen`).
QtObject {
    id: reader

    required property var core
    required property var store
    required property var acts

    property var thread: null
    property bool loading: false
    property string openId: ""
    property bool images: false
    property int gen: 0

    function open(id) {
        openId = id;
        images = false;
        thread = null;
        load(false, true);
    }

    function close() {
        gen++;
        openId = "";
        thread = null;
        loading = false;
        images = false;
    }

    function showImages() {
        if (openId === "")
            return;
        images = true;
        load(false, false);
    }

    // A server change: the open thread again, quietly.
    function refresh() {
        if (openId !== "" && !loading)
            load(true, false);
    }

    // `quiet` keeps `loading` off; `markRead` marks it read once loaded.
    function load(quiet, markRead) {
        const g = ++gen;
        const account = store.account;
        const id = openId;
        loading = !quiet;
        core.request("thread", {
            account: account,
            thread: id,
            images: images
        }, (ok, r, message) => {
            if (g !== gen)
                return;
            loading = false;
            if (!ok) {
                if (!quiet)
                    store.toast(qsTrId("mail.mailReader.couldntOpenTheConversation").arg(Texts.error(r, message)), null);
                return;
            }
            thread = quiet ? merge(thread, r) : r;
            if (markRead && r.thread.unread)
                acts.run(account, "read", [id], "", false);
        });
    }

    // `fresh` with the old message objects kept where the body is the
    // same, and the old array itself when nothing changed at all.
    function merge(old, fresh) {
        if (!old || old.thread.id !== fresh.thread.id)
            return fresh;
        const byId = {};
        for (const m of old.messages)
            byId[m.id] = m;
        let same = old.messages.length === fresh.messages.length;
        const messages = fresh.messages.map((m, i) => {
            const was = byId[m.id];
            const body = was && was.html === m.html && was.text === m.text && was.remoteImages === m.remoteImages;
            const keep = body && was.unread === m.unread && was.starred === m.starred ? was : body ? Object.assign({}, was, {
                unread: m.unread,
                starred: m.starred
            }) : m;
            same = same && keep === old.messages[i];
            return keep;
        });
        return {
            thread: fresh.thread,
            messages: same ? old.messages : messages
        };
    }
}
