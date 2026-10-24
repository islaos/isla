pragma Singleton

// Notification daemon service: history, Do Not Disturb, and routing new ones to the island's temporary glances, ears and Pending.

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.services.core
import qs.services.demo
import qs.services.desktop
import qs.services.island
import qs.services.state
import qs.services.paseo
import qs.services.system

// The session's notification daemon (org.freedesktop.Notifications).
//
// Every notification lands in the history, newest first (critical ones
// pinned above the rest until dismissed), capped at `historyLimit` (older
// ones are dismissed). Unless Do Not Disturb, the x-isla-quiet hint, a
// muted app or Paseo's own (the agents glance shows those while its
// bridge is connected) holds it back (critical ones always pass), it is
// presented on the island of the focused monitor (gestures SPEC 2.4, 2.5):
// a passive island takes it as a temporary glance (5 s; a critical one
// stays until acted on); a busy one (a view, an app, the launcher, a
// bubble card, edit, the menu) shows an ear beside it and keeps it in
// Pending at once.
// Transient notifications, which ask not to be kept, are expired instead
// of kept. Demo mode (Demo) holds every real one back, critical ones too,
// and lets only its fakes through (DemoNotices).
Singleton {
    id: root

    readonly property int historyLimit: 20
    readonly property bool islaLock: (Quickshell.env("ISLA_LOCKER") ?? "") !== ""

    readonly property var history: {
        const all = server.trackedNotifications.values.slice().reverse();
        const critical = n => n.urgency === NotificationUrgency.Critical;
        return all.filter(critical).concat(all.filter(n => !critical(n)));
    }

    // Muted apps (Mute {app} for 1 h): app key to the time it ends.
    property var muted: ({})
    // Arrival times by notification id, for the history.
    property var arrived: ({})
    // Who answers replies, by desktop entry (addReplier).
    property var repliers: ({})

    function keyOf(n) {
        return "notif:" + n.id;
    }

    // Its temporary glance entry; `reply` opens its banner with the reply
    // field focused.
    function glanceEntry(n, reply) {
        const who = summaryOf(n);
        return {
            key: keyOf(n),
            id: "notification",
            kind: "temp",
            data: {
                n: n,
                reply: reply === true
            },
            dwell: n.urgency === NotificationUrgency.Critical ? 0 : 5000,
            spoken: "Notification, " + who + (bodyOf(n) ? ": " + bodyOf(n) : "")
        };
    }

    // What the views print: the real words, or in demo mode the app's name
    // and "New message" for a real notification.
    function summaryOf(n) {
        return n ? DemoNotices.summary(n) : "";
    }

    function bodyOf(n) {
        return n ? DemoNotices.body(n) : "";
    }

    // A picture sent with it (an avatar, a cover), else Isla's own icon for
    // the app, else its icon (a theme name, a path or a URL), else the
    // desktop entry's icon. Empty when nothing resolves, so the view can
    // draw its own fallback instead of the icon provider's missing-icon
    // checkerboard. In demo mode a real one gets no file or URL icon (a
    // screenshot sends itself as its icon).
    function iconFor(n) {
        if (!n)
            return "";
        if (hasPicture(n))
            return n.image;
        const own = AppIcons.lookup([n.desktopEntry, n.appName]);
        if (own)
            return own;
        for (const icon of [themedName(n.image), n.appIcon]) {
            if (!icon)
                continue;
            if (icon.includes("/") && DemoNotices.masks(n))
                continue;
            if (icon.startsWith("/"))
                return "file://" + icon;
            if (icon.includes("://"))
                return icon;
            const themed = Quickshell.iconPath(icon, true);
            if (themed)
                return themed;
        }
        const entry = entryFor(n);
        return entry ? Quickshell.iconPath(entry.icon, true) : "";
    }

    // Isla's own icon for the app behind a picture (a Slack sender's
    // face): a small mark on the picture's corner. Empty without either.
    function markFor(n) {
        return hasPicture(n) ? AppIcons.lookup([n.desktopEntry, n.appName]) || "" : "";
    }

    // Senders that pass an icon name as the image get a theme icon URL
    // back; that is an icon, not a picture.
    function themedName(image) {
        return image && image.startsWith("image://icon/") ? image.substring(13).split("?")[0] : "";
    }

    // A real notification's picture (a face) stays hidden in demo mode.
    function hasPicture(n) {
        return n !== null && n.image !== "" && themedName(n.image) === "" && !DemoNotices.masks(n);
    }

    function entryFor(n) {
        if (n.desktopEntry) {
            const byId = DesktopEntries.byId(n.desktopEntry);
            if (byId)
                return byId;
        }
        return n.appName ? DesktopEntries.heuristicLookup(n.appName) : null;
    }

    function arrivedAt(n) {
        return arrived[n.id] ?? new Date();
    }

    // Actions other than the default one, which a click on the body runs;
    // none for a real notification in demo mode (their labels may name
    // someone).
    function buttonsFor(n) {
        return n && !DemoNotices.masks(n) ? n.actions.filter(a => a.identifier !== "default") : [];
    }

    // A click on a notification: its default action when it has one, then
    // the sending app's window, started if it isn't running. The action
    // alone is not enough: on Wayland an app cannot raise its own window
    // (Slack and other Electron apps get the click but stay behind, or
    // minimized), so focus would stay wherever it was. Isla's own apps
    // (desktop entry "isla-...", e.g. the Slack view) have no window: their
    // action opens them in the island. Says what it did: "invoked" (the
    // default action ran), "focused", "launched" (hypr-focus-or-launch,
    // once no window matched) or "none".
    function open(n) {
        const fallback = n.actions.find(a => a.identifier === "default");
        if (fallback)
            fallback.invoke();
        const own = fallback && n.desktopEntry.startsWith("isla-");
        let did = fallback ? "invoked" : "none";
        if (!own && Windows.focusApp([n.desktopEntry, n.appName]))
            did = fallback ? did : "focused";
        else if (!own && !fallback) {
            const entry = entryFor(n);
            if (entry) {
                IslaState.focusOrLaunch(entry);
                did = "launched";
            }
        }
        dismiss(n);
        return did;
    }

    function invoke(n, action) {
        action.invoke();
        if (!n.resident)
            dismiss(n);
        else
            hide(n);
    }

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

    // Closes it for good: off the island and out of the history.
    function dismiss(n) {
        hide(n);
        if (n.tracked)
            n.dismiss();
    }

    // Off the island (its glance, its ear, Pending); it stays in the
    // history unless it is transient.
    function hide(n) {
        release(n);
        if (n.transient && n.tracked)
            n.expire();
    }

    // Mark as read: its glance flies up and away; history keeps it.
    function markRead(n) {
        Pending.remove(n);
        for (const d of Decks.all) {
            d.temps.dismiss(keyOf(n));
            d.bubbles.dropEar(keyOf(n));
        }
    }

    function release(n) {
        Pending.remove(n);
        for (const d of Decks.all) {
            d.temps.gone(keyOf(n));
            d.bubbles.dropEar(keyOf(n));
        }
    }

    function clearHistory() {
        Pending.clear();
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
    }

    // Opens its banner on `deck` (the "notification" screen), from its
    // glance, its ear, Pending or the notifications screen; `reply`
    // focuses the reply field. Seen there, it leaves Pending.
    function show(deck, n, reply) {
        const e = glanceEntry(n, reply);
        Pending.remove(n);
        if (deck.temps.has(e.key))
            deck.temps.open(e.key, "notification", e);
        else
            deck.openScreen("notification", e);
    }

    function appKey(n) {
        return n.desktopEntry || n.appName || "";
    }

    function isMuted(n) {
        return (muted[appKey(n)] ?? 0) > Date.now();
    }

    // Paseo's desktop app notifies of the same prompts and finished turns
    // the island shows through isla-paseo: while that is connected they
    // go to the history only.
    function fromPaseo(n) {
        return Paseo.online && (n.desktopEntry === "paseo-desktop" || n.appName === "Paseo");
    }

    // Mute {app} for `ms`: its notifications go to the history only;
    // again lifts it.
    function mute(n, ms) {
        const next = Object.assign({}, muted);
        if (isMuted(n))
            delete next[appKey(n)];
        else
            next[appKey(n)] = Date.now() + ms;
        muted = next;
    }

    // On the focused island: a temporary glance when it is passive, else
    // an ear and Pending. While Isla's lock holds the session (its option
    // on, ISLA_LOCKER, and IslaSystem.locked) nothing shows under the lock
    // screen: it waits in Pending, whose count the lock screen shows
    // (LockFactsFile), never the content.
    function present(n) {
        const deck = Decks.focused();
        if (!deck)
            return;
        if (IslaSystem.locked && root.islaLock) {
            keep(n);
            return;
        }
        const e = glanceEntry(n, false);
        const took = deck.temps.announce(e, {
            key: e.key,
            glyph: Theme.glyph.bell,
            icon: iconFor(n),
            title: summaryOf(n),
            open: () => root.show(deck, n, false)
        });
        if (!took)
            keep(n);
    }

    function keep(n) {
        if (n.transient)
            n.expire();
        else
            Pending.add(n);
    }

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;
            root.arrived = Object.assign({}, root.arrived, {
                [n.id]: new Date()
            });
            n.closed.connect(() => {
                root.release(n);
                delete root.arrived[n.id];
            });

            const all = trackedNotifications.values.slice();
            for (let i = 0; i < all.length - root.historyLimit; i++)
                all[i].dismiss();

            // The hint x-isla-quiet (Isla's Slack for channel messages)
            // asks for the history only, like Do Not Disturb and a muted
            // app. Demo mode holds real ones back and shows its fakes.
            const fake = DemoNotices.isFake(n);
            const quiet = !fake && (IslaState.dnd || n.hints["x-isla-quiet"] === true || root.isMuted(n) || root.fromPaseo(n));
            if (!(Demo.active && !fake) && (!quiet || n.urgency === NotificationUrgency.Critical))
                root.present(n);
            else if (n.transient)
                n.expire();
        }
    }
}
