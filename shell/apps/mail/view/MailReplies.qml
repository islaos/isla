// The reply side of the mail view: the draft being written, kept per thread, sent or discarded.
import QtQuick
import qs.apps.mail
import "compose/draft.js" as Draft

// Works on the draft, the send state and the open thread of MailState (`owner`).
QtObject {
    id: root

    required property var owner

    // Keeps the open thread's unsent owner.draft for when it opens again.
    function stash() {
        if (owner.draft && owner.openId !== "")
            owner.kept[owner.openId] = owner.draft;
        owner.draft = null;
    }

    // r, a, f: on the open thread's last message; from the list, once it opens.
    function reply(mode) {
        if (!owner.loaded) {
            if (!owner.reading && owner.cursorId === "")
                return;
            owner.pendingReply = mode;
            if (!owner.reading)
                owner.openCursor();
            return;
        }
        const msgs = owner.loaded.messages || [];
        if (!msgs.length)
            return;
        owner.pendingReply = "";
        owner.sendError = "";
        owner.draft = Draft.make(mode, msgs[msgs.length - 1], owner.me);
        owner.composerFocusRequested();
    }

    function threadLoaded() {
        if (owner.pendingReply !== "" && owner.loaded)
            reply(owner.pendingReply);
    }

    function discard() {
        owner.draft = null;
        owner.sendError = "";
        owner.keysRequested();
    }

    function send() {
        if (!owner.draft || owner.sending)
            return;
        owner.sending = true;
        owner.sendError = "";
        MailStore.send(owner.draft, (ok, error) => {
            owner.sending = false;
            if (ok) {
                owner.draft = null;
                owner.keysRequested();
            } else {
                owner.sendError = error || qsTrId("mail.mailReplies.theMessageWasNotSent");
            }
        });
    }
}
