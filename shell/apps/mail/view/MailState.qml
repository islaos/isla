// What the mail view holds beyond the store: the list cursor, the open thread, the reply draft, the search and the triage actions on them.
import QtQuick
import Quickshell
import qs.apps.mail
import qs.services.core
import "compose/draft.js" as Draft

QtObject {
    id: state

    // The thread the list's cursor is on, and the one open in the reader.
    property string cursorId: ""
    property string openId: ""
    readonly property bool reading: openId !== ""
    // The reply being written: {mode, source, to, cc, bcc, subject, text}, or null.
    property var draft: null
    property bool sending: false
    property string sendError: ""
    // The thread whose remote images the user asked for.
    property string imagesFor: ""
    // Unsent drafts of threads closed meanwhile, by thread id: back when the thread opens again.
    property var kept: ({})
    // A reply asked for (r, a, f) before the thread had loaded.
    property string pendingReply: ""
    // The list shown before a search, to go back to when it is cleared.
    property var beforeSearch: null

    // Another account: nothing on screen belongs to it any more.
    readonly property Connections accountWatch: Connections {
        target: MailStore

        function onAccountChanged() {
            state.leaveAccount();
        }
    }

    readonly property var threads: MailStore.threads || []
    readonly property int cursorIndex: indexOf(cursorId)
    readonly property var loaded: MailStore.thread && MailStore.thread.thread && MailStore.thread.thread.id === openId ? MailStore.thread : null
    readonly property var messages: loaded ? loaded.messages : []
    readonly property string me: {
        const a = (MailStore.accounts || []).find(x => x.id === MailStore.account);
        return a ? a.email : "";
    }

    signal searchFocusRequested
    signal composerFocusRequested
    signal keysRequested
    // A line for the view's toast.
    signal noticed(string text)

    function leaveAccount() {
        const wasReading = reading;
        openId = "";
        cursorId = "";
        draft = null;
        kept = {};
        pendingReply = "";
        beforeSearch = null;
        imagesFor = "";
        sendError = "";
        if (wasReading)
            MailStore.close();
        keysRequested();
    }

    function indexOf(id) {
        return id === "" ? -1 : threads.findIndex(t => t.id === id);
    }

    // The thread the actions apply to: the open one, else the cursor's.
    function target() {
        if (loaded)
            return loaded.thread;
        const i = reading ? indexOf(openId) : cursorIndex;
        return i >= 0 ? threads[i] : null;
    }

    function move(delta) {
        if (!threads.length)
            return;
        const i = cursorIndex < 0 ? (delta > 0 ? 0 : threads.length - 1) : Math.max(0, Math.min(threads.length - 1, cursorIndex + delta));
        cursorId = threads[i].id;
        if (reading)
            open(cursorId);
        if (i >= threads.length - 5 && MailStore.more && !MailStore.loading)
            MailStore.loadMore();
    }

    function open(id) {
        if (id === "")
            return;
        cursorId = id;
        if (openId === id && loaded)
            return;
        stash();
        openId = id;
        draft = kept[id] || null;
        delete kept[id];
        sendError = "";
        imagesFor = "";
        MailStore.open(id);
    }

    function openCursor() {
        if (cursorId === "" && threads.length)
            cursorId = threads[0].id;
        open(cursorId);
    }

    function closeReader() {
        if (!reading)
            return;
        stash();
        openId = "";
        pendingReply = "";
        MailStore.close();
        keysRequested();
    }

    // Keeps the open thread's unsent draft for when it opens again.
    function stash() {
        if (draft && openId !== "")
            kept[openId] = draft;
        draft = null;
    }

    // The neighbour that takes the cursor when `id` leaves the list.
    function neighbour(id) {
        const i = indexOf(id);
        if (i < 0)
            return "";
        const next = threads[i + 1] || threads[i - 1];
        return next ? next.id : "";
    }

    // Archive, trash, spam: the thread leaves the list; the reader goes back to it.
    function remove(op) {
        const t = target();
        if (!t)
            return;
        const next = neighbour(t.id);
        MailStore.act(op, [t.id]);
        if (reading)
            closeReader();
        cursorId = next;
    }

    function toggleStar() {
        const t = target();
        if (t)
            MailStore.act(t.starred ? "unstar" : "star", [t.id]);
    }

    function markUnread() {
        const t = target();
        if (!t)
            return;
        MailStore.act("unread", [t.id]);
        closeReader();
    }

    // r, a, f: on the open thread's last message; from the list, once it opens.
    function reply(mode) {
        if (!loaded) {
            if (!reading && cursorId === "")
                return;
            pendingReply = mode;
            if (!reading)
                openCursor();
            return;
        }
        const msgs = loaded.messages || [];
        if (!msgs.length)
            return;
        pendingReply = "";
        sendError = "";
        draft = Draft.make(mode, msgs[msgs.length - 1], me);
        composerFocusRequested();
    }

    function threadLoaded() {
        if (pendingReply !== "" && loaded)
            reply(pendingReply);
    }

    // A link from a message, to the default browser or mail app (ISLA_XDG_OPEN in the sandbox).
    function openLink(url) {
        if (/^(https?|mailto):/i.test(url))
            AppLaunch.run([Quickshell.env("ISLA_XDG_OPEN") || "xdg-open", url]);
    }

    function discard() {
        draft = null;
        sendError = "";
        keysRequested();
    }

    function send() {
        if (!draft || sending)
            return;
        sending = true;
        sendError = "";
        MailStore.send(draft, (ok, error) => {
            state.sending = false;
            if (ok) {
                state.draft = null;
                state.keysRequested();
            } else {
                state.sendError = error || "The message was not sent.";
            }
        });
    }

    function goBox(box, category) {
        beforeSearch = null;
        closeReader();
        cursorId = "";
        MailStore.show(box, category || "", "");
    }

    // Gmail's own search over all mail; an empty query goes back to the list before it.
    function search(query) {
        const q = query.trim();
        const v = MailStore.view || {};
        if (q === "") {
            const back = beforeSearch || {
                box: "inbox",
                category: "primary"
            };
            beforeSearch = null;
            if (v.query)
                MailStore.show(back.box, back.category, "");
            return;
        }
        if (!beforeSearch)
            beforeSearch = {
                box: v.box || "inbox",
                category: v.category || ""
            };
        closeReader();
        cursorId = "";
        MailStore.show("all", "", q);
    }
}
