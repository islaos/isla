pragma Singleton

// Notification daemon service: history, Do Not Disturb, and the queue of banners to show.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.services.desktop
import qs.services.state
import qs.services.system

// The session's notification daemon (org.freedesktop.Notifications).
//
// Every notification lands in the history, newest first (critical ones
// pinned above the rest until dismissed), capped at `historyLimit` (older
// ones are dismissed). Unless Do Not Disturb holds it back, it also joins
// the banner queue: the head of the queue is presented by the island on the
// monitor that had focus when it arrived, for as long as its timeout says,
// then the next one takes its place.
//
// An island the user has open (the hover panel, the launcher, an app view:
// see IslaWindow.busy) never changes for a notification. One routed there
// goes to the history only, critical ones included, which is why those sit
// at the top of it; banners already queued there are dropped (they are in
// the history too) so closing the view replays nothing stale. Transient
// notifications, which ask not to be kept, are expired instead, as under Do
// Not Disturb.
Singleton {
    id: root

    readonly property int historyLimit: 20

    readonly property var history: {
        const all = server.trackedNotifications.values.slice().reverse();
        const critical = n => n.urgency === NotificationUrgency.Critical;
        return all.filter(critical).concat(all.filter(n => !critical(n)));
    }
    property var queue: []
    readonly property var current: queue.length > 0 ? queue[0] : null
    // Output the banner is presented on.
    property string screen: ""
    // A hovered banner holds still.
    property bool paused: false
    // Arrival times by notification id, for the history.
    property var arrived: ({})
    // Outputs whose island is open, by name (setBusy).
    property var busyScreens: ({})
    // Who answers replies, by desktop entry (addReplier).
    property var repliers: ({})

    // Critical banners stay until acted on; otherwise the sender's timeout
    // (clamped so a banner can be read and never camps), else 4 s for low
    // urgency and 6 s for normal.
    function dwellFor(n) {
        if (n.urgency === NotificationUrgency.Critical)
            return 0;
        if (n.expireTimeout > 0)
            return Math.max(3000, Math.min(20000, n.expireTimeout * 1000));
        return n.urgency === NotificationUrgency.Low ? 4000 : 6000;
    }

    // A picture sent with it (an avatar, a cover), else Isla's own icon for
    // the app, else its icon (a theme name, a path or a URL), else the
    // desktop entry's icon. Empty when nothing resolves, so the view can
    // draw its own fallback instead of the icon provider's missing-icon
    // checkerboard.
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

    function hasPicture(n) {
        return n !== null && n.image !== "" && themedName(n.image) === "";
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

    // Actions other than the default one, which a click on the body runs.
    function buttonsFor(n) {
        return n ? n.actions.filter(a => a.identifier !== "default") : [];
    }

    // A click on a notification: its default action when it has one, then
    // the sending app's window, started if it isn't running. The action
    // alone is not enough: on Wayland an app cannot raise its own window
    // (Slack and other Electron apps get the click but stay behind, or
    // minimized), so focus would stay wherever it was. Isla's own apps
    // (desktop entry "isla-...", e.g. the Slack view) have no window: their
    // action opens them in the island.
    function open(n) {
        const fallback = n.actions.find(a => a.identifier === "default");
        if (fallback)
            fallback.invoke();
        const own = fallback && n.desktopEntry.startsWith("isla-");
        if (!own && !Windows.focusApp([n.desktopEntry, n.appName]) && !fallback) {
            const entry = entryFor(n);
            if (entry)
                IslaState.focusOrLaunch(entry);
        }
        dismiss(n);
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
    // cannot be answered from the island.
    function replyTarget(n) {
        if (!n || !repliers[n.desktopEntry])
            return "";
        const target = n.hints["x-isla-reply"];
        return typeof target === "string" ? target : "";
    }

    // Sends `text` as a reply; done(ok) reports the outcome. What a sent
    // reply does to the notification is the caller's (the banner dismisses
    // it, see ReplyField).
    function reply(n, text, done) {
        const target = replyTarget(n);
        if (target === "" || text.trim() === "")
            done(false);
        else
            repliers[n.desktopEntry](target, text, done);
    }

    // Closes it for good: off the banner and out of the history.
    function dismiss(n) {
        hide(n);
        if (n.tracked)
            n.dismiss();
    }

    // Ends its banner; it stays in the history.
    function hide(n) {
        const wasCurrent = n === current;
        queue = queue.filter(q => q !== n);
        if (wasCurrent && n.transient && n.tracked)
            n.expire();
    }

    function clearHistory() {
        queue = [];
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
    }

    // Each island reports whether it is open. Opening one over a banner
    // drops the queue routed to it: the history already has those.
    function setBusy(output, busy) {
        if ((busyScreens[output] === true) === busy)
            return;
        const next = Object.assign({}, busyScreens);
        if (busy)
            next[output] = true;
        else
            delete next[output];
        busyScreens = next;
        if (busy && output === screen) {
            const dropped = queue;
            queue = [];
            for (const n of dropped)
                if (n.transient && n.tracked)
                    n.expire();
        }
    }

    function present(n) {
        if (queue.includes(n))
            return;
        if (queue.length === 0) {
            const focused = Hyprland.focusedMonitor;
            screen = focused ? focused.name : IslaState.primaryScreen;
        }
        if (busyScreens[screen] === true) {
            if (n.transient)
                n.expire();
            return;
        }
        queue = queue.concat([n]);
    }

    // A new head, or a banner let go after hovering, gets its full time.
    function rearm() {
        dwell.stop();
        if (current === null || paused)
            return;
        const ms = dwellFor(current);
        if (ms > 0) {
            dwell.interval = ms;
            dwell.start();
        }
    }

    onCurrentChanged: {
        paused = false;
        rearm();
    }
    onPausedChanged: rearm()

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
                root.queue = root.queue.filter(q => q !== n);
                delete root.arrived[n.id];
            });

            const all = trackedNotifications.values.slice();
            for (let i = 0; i < all.length - root.historyLimit; i++)
                all[i].dismiss();

            // The hint x-isla-quiet (Isla's Slack for channel messages)
            // asks for the history only, like Do Not Disturb.
            const quiet = IslaState.dnd || n.hints["x-isla-quiet"] === true;
            if (!quiet || n.urgency === NotificationUrgency.Critical)
                root.present(n);
            else if (n.transient)
                n.expire();
        }
    }

    Timer {
        id: dwell

        onTriggered: {
            if (root.current)
                root.hide(root.current);
        }
    }
}
