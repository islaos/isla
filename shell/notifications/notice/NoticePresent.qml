pragma Singleton

// Presents a new notification on the focused island: temporary glance, ear or Pending.

import QtQuick
import qs.notifications
import Quickshell
import Quickshell.Services.Notifications
import qs.services.core
import qs.services.island
import qs.services.paseo
import qs.services.system
import qs.services.demo
import qs.services.desktop
import qs.services.state

Singleton {
    // Its temporary glance entry; `reply` opens its banner with the reply
    // field focused.
    function glanceEntry(n, reply) {
        const who = NotificationCenter.summaryOf(n);
        return {
            key: NotificationCenter.keyOf(n),
            id: "notification",
            kind: "temp",
            data: {
                n: n,
                reply: reply === true
            },
            dwell: n.urgency === NotificationUrgency.Critical ? 0 : 5000,
            spoken: "Notification, " + who + (NotificationCenter.bodyOf(n) ? ": " + NotificationCenter.bodyOf(n) : "")
        };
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

    // Paseo's desktop app notifies of the same prompts and finished turns
    // the island shows through isla-paseo: while that is connected they
    // go to the history only.
    function fromPaseo(n) {
        return Paseo.online && (n.desktopEntry === "paseo-desktop" || n.appName === "Paseo");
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
        if (IslaSystem.locked && (Quickshell.env("ISLA_LOCKER") ?? "") !== "") {
            keep(n);
            return;
        }
        const e = glanceEntry(n, false);
        const took = deck.temps.announce(e, {
            key: e.key,
            glyph: Theme.glyph.bell,
            icon: NoticePicture.iconFor(n),
            title: NotificationCenter.summaryOf(n),
            open: () => NoticePresent.show(deck, n, false)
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
            const entry = NoticePicture.entryFor(n);
            if (entry) {
                IslaState.focusOrLaunch(entry);
                did = "launched";
            }
        }
        NotificationCenter.dismiss(n);
        return did;
    }
}
