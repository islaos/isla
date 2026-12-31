// How temporary glances leave: kept in Pending, dropped, gone, expired, or opened into a view.
import QtQuick
import qs.services.island
import qs.services.state

// Part of TempState. A temp on screen first goes back to its origin with
// the pager spring (`leave`), then out of the carousel once the pager
// settles there (TempPaging); one off screen is dropped at once.
QtObject {
    id: exits

    required property var temps

    // Paged away or run out off screen: a notification is kept in
    // Pending (a transient one, which asks not to be kept, expires).
    function keep(key) {
        const e = temps.entry(key);
        const n = e && e.data ? e.data.n : null;
        if (n && n.transient)
            drop(key, "expired");
        else if (n) {
            Pending.add(n);
            drop(key, "keep");
            temps.deck.say(qsTrId("pill.tempExit.savedToPending").arg(Pending.count));
        } else
            drop(key, "away");
    }

    // The sender closed it, or it was handled elsewhere: off screen it
    // just leaves; on screen the pager goes back to its origin first.
    function gone(key) {
        if (!temps.has(key))
            return;
        if (temps.deck.currentKey === key && temps.deck.openView === "")
            leave(key, "gone");
        else
            drop(key, "gone");
    }

    // A click: opens `view` ("glance" opens `target`'s card, else a screen
    // with `target` as its entry) and parks the pager on the origin under
    // it, so closing lands back there.
    function open(key, view, target) {
        const deck = temps.deck;
        if (!temps.has(key))
            return;
        mark(key, "open");
        const origin = originOf(key);
        if (view === "glance")
            deck.open(target);
        else
            deck.openScreen(view, target);
        if (deck.currentKey === key) {
            temps.local();
            deck.jumpTo(origin, 1);
        } else
            drop(key, "open");
    }

    function originOf(key) {
        const e = temps.entry(key);
        if (e && temps.deck.indexOf(e.after) >= 0)
            return e.after;
        const rest = temps.deck.home.restTarget();
        return rest ? rest.key : "home"; // i18n: not text
    }

    function mark(key, how) {
        temps.leaving = Object.assign({}, temps.leaving, {
            [key]: how
        });
    }

    // Back to the origin with the pager spring, then out of the carousel
    // once the pager settles there (onChanged).
    function leave(key, how) {
        const deck = temps.deck;
        if (temps.leaving[key])
            return;
        mark(key, how);
        if (deck.currentKey !== key) {
            drop(key, how);
            return;
        }
        deck.say(how === "dismiss" ? qsTrId("pill.tempExit.dismissed") : qsTrId("pill.tempExit.gone"));
        temps.local();
        deck.go(deck.indexOf(originOf(key)));
    }

    function drop(key, how) {
        const e = temps.entry(key);
        if (!e)
            return;
        const next = Object.assign({}, temps.leaving);
        delete next[key];
        temps.leaving = next;
        temps.counts.forget(key);
        temps.list = temps.list.filter(x => x.key !== key);
        const n = e.data ? e.data.n : null;
        if (n && n.transient && n.tracked && how !== "keep" && how !== "open")
            n.expire();
    }

    function expire(key) {
        const e = temps.entry(key);
        if (temps.deck.currentKey === key)
            leave(key, "timeout");
        else if (e.id === "notification")
            keep(key);
        else
            drop(key, "timeout");
    }
}
