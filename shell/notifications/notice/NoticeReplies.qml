pragma Singleton

// Who answers a notification from the island: the apps that registered a replier, and sending a reply through it.
import Quickshell
import qs.services.core
import qs.services.demo

Singleton {
    id: root

    // Who answers replies, by desktop entry (addReplier).
    property var repliers: ({})

    // Apps that can answer a notification from the island register a
    // replier for their desktop entry: fn(target, text, done), where
    // `target` is the notification's x-isla-reply hint and done(ok) is
    // called once the reply is sent or failed. Isla's web apps do
    // (PageReplies).
    function addReplier(desktopEntry, fn) {
        repliers = Object.assign({}, repliers, {
            [desktopEntry]: fn
        });
    }

    // What a reply to it answers (a conversation, a thread), "" when it
    // cannot be answered from the island. Demo mode's fakes can.
    function replyTarget(n) {
        if (!n || !(repliers[n.desktopEntry] || DemoNotices.isFake(n)))
            return "";
        const target = n.hints["x-isla-reply"];
        return typeof target === "string" ? target : "";
    }

    // Sends `text` as a reply; done(ok) reports the outcome. What a sent
    // reply does to the notification is the caller's (the banner dismisses
    // it, see ReplyField). In demo mode nothing is sent: a fake "Sent".
    function reply(n, text, done) {
        const target = replyTarget(n);
        if (target === "" || text.trim() === "")
            done(false);
        else if (Demo.active || DemoNotices.isFake(n))
            DemoNotices.fakeReply(done);
        else
            repliers[n.desktopEntry](target, text, done);
    }
}
