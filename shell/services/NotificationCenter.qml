pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications

// The session's notification daemon (org.freedesktop.Notifications).
//
// Every notification lands in the history, newest first, capped at
// `historyLimit` (older ones are dismissed). Unless Do Not Disturb holds it
// back, it also joins the banner queue: the head of the queue is presented
// by the island on the monitor that had focus when it arrived, for as long
// as its timeout says, then the next one takes its place.
Singleton {
    id: root

    readonly property int historyLimit: 20

    readonly property var history: server.trackedNotifications.values.slice().reverse()
    property var queue: []
    readonly property var current: queue.length > 0 ? queue[0] : null
    // Output the banner is presented on.
    property string screen: ""
    // A hovered banner holds still.
    property bool paused: false
    // Arrival times by notification id, for the history.
    property var arrived: ({})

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
    // minimized), so focus would stay wherever it was.
    function open(n) {
        const fallback = n.actions.find(a => a.identifier === "default");
        if (fallback)
            fallback.invoke();
        if (!Windows.focusApp([n.desktopEntry, n.appName]) && !fallback) {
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

    function present(n) {
        if (queue.includes(n))
            return;
        if (queue.length === 0) {
            const focused = Hyprland.focusedMonitor;
            screen = focused ? focused.name : IslaState.primaryScreen;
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

            if (!IslaState.dnd || n.urgency === NotificationUrgency.Critical)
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
