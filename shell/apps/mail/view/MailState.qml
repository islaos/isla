// What the mail view holds beyond the store: the list cursor, the open thread, the reply draft, the search and the triage actions on them.
import QtQuick
import qs.apps.mail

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
        replies.stash();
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
        replies.stash();
        openId = "";
        pendingReply = "";
        MailStore.close();
        keysRequested();
    }

    // The triage actions and the reply draft, in their own parts.
    readonly property MailTriage triage: MailTriage {
        owner: state
    }
    readonly property MailReplies replies: MailReplies {
        owner: state
    }
}
