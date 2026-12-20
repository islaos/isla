pragma Singleton

// Notification daemon service: history, Do Not Disturb, and routing new ones to the island's temporary glances, ears and Pending.

import QtQuick
import qs.notifications.undo
import qs.notifications.notice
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

    readonly property var history: {
        const all = server.trackedNotifications.values.slice().reverse().filter(n => !clearing.held.includes(n));
        const critical = n => n.urgency === NotificationUrgency.Critical;
        return all.filter(critical).concat(all.filter(n => !critical(n)));
    }

    // Arrival times by notification id, for the history.
    property var arrived: ({})

    function keyOf(n) {
        return "notif:" + n.id;
    }

    function glanceEntry(n, reply) {
        return NoticePresent.glanceEntry(n, reply);
    }

    // What the views print: the real words, or in demo mode the app's name
    // and "New message" for a real notification.
    function summaryOf(n) {
        return n ? DemoNotices.summary(n) : "";
    }

    function bodyOf(n) {
        return n ? DemoNotices.body(n) : "";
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

    // A click on a notification (see NoticePresent.open).
    function open(n) {
        return NoticePresent.open(n);
    }

    function invoke(n, action) {
        action.invoke();
        if (!n.resident)
            dismiss(n);
        else
            hide(n);
    }

    // Apps register their repliers here (NoticeReplies).
    function addReplier(desktopEntry, fn) {
        NoticeReplies.addReplier(desktopEntry, fn);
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

    // Clear all: with `undoable` the history empties at once and clearing
    // is final only after ClearUndo.window; clearing.undo() brings it back.
    function clearHistory(undoable) {
        clearing.run(server.trackedNotifications.values, undoable === true);
    }

    function show(deck, n, reply) {
        NoticePresent.show(deck, n, reply);
    }

    function fromPaseo(n) {
        return NoticePresent.fromPaseo(n);
    }

    function present(n) {
        NoticePresent.present(n);
    }

    property ClearUndo clearing: ClearUndo {}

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
            const quiet = !fake && (IslaState.dnd || n.hints["x-isla-quiet"] === true || NoticeMute.isMuted(n) || root.fromPaseo(n));
            if (!(Demo.active && !fake) && (!quiet || n.urgency === NotificationUrgency.Critical))
                root.present(n);
            else if (n.transient)
                n.expire();
        }
    }
}
