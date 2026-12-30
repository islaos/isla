// The triage actions of the mail view: archive, trash, star, unread, box changes, search and links.
import QtQuick
import Quickshell
import qs.apps.mail
import qs.services.core

// Acts (for `owner`, the MailState) on the thread it points at (the open one, else the cursor's).
QtObject {
    id: root

    required property var owner

    // The neighbour that takes the cursor when `id` leaves the list.
    function neighbour(id) {
        const i = owner.indexOf(id);
        if (i < 0)
            return "";
        const next = owner.threads[i + 1] || owner.threads[i - 1];
        return next ? next.id : "";
    }

    // Archive, trash, spam: the thread leaves the list; the reader goes back to it.
    function remove(op) {
        const t = owner.target();
        if (!t)
            return;
        const next = neighbour(t.id);
        MailStore.act(op, [t.id]);
        if (owner.reading)
            owner.closeReader();
        owner.cursorId = next;
    }

    function toggleStar() {
        const t = owner.target();
        if (t)
            MailStore.act(t.starred ? "unstar" : "star", [t.id]);
    }

    function markUnread() {
        const t = owner.target();
        if (!t)
            return;
        MailStore.act("unread", [t.id]);
        owner.closeReader();
    }

    // A link from a message, to the default browser or mail app (ISLA_XDG_OPEN in the sandbox).
    function openLink(url) {
        if (/^(https?|mailto):/i.test(url))
            AppLaunch.run([Quickshell.env("ISLA_XDG_OPEN") || "xdg-open", url]); // i18n: not text
    }

    function goBox(box, category) {
        owner.beforeSearch = null;
        owner.closeReader();
        owner.cursorId = "";
        MailStore.show(box, category || "", "");
    }

    // Gmail's own search over all mail; an empty query goes back to the list before it.
    function search(query) {
        const q = query.trim();
        const v = MailStore.view || {};
        if (q === "") {
            const back = owner.beforeSearch || {
                box: "inbox",
                category: "primary"
            };
            owner.beforeSearch = null;
            if (v.query)
                MailStore.show(back.box, back.category, "");
            return;
        }
        if (!owner.beforeSearch)
            owner.beforeSearch = {
                box: v.box || "inbox",
                category: v.category || ""
            };
        owner.closeReader();
        owner.cursorId = "";
        MailStore.show("all", "", q);
    }
}
