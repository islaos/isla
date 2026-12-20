// The Agenda card's keys: arrows move the focus, Enter opens, J joins, N creates, A opens the app, Esc leaves.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.calendar
import "agenda-events.js" as Events
import "../../widgets/fmt.js" as Fmt

// Acts on the card's `session`; `key` tells whether the press was the card's.
QtObject {
    id: keys

    required property var target

    // Up/Down: starts at the first (or last) row, or moves on from the focused one.
    function move(dir) {
        const order = target.view.order;
        if (!order.length)
            return;
        const i = order.indexOf(target.focusId);
        const j = i < 0 ? (dir > 0 ? 0 : order.length - 1) : Math.max(0, Math.min(order.length - 1, i + dir));
        target.focusShown = true;
        target.focusId = order[j];
        target.revealRequested(target.focusId, false);
    }

    // J: the focused meeting if it has a link and has not ended, else the next one with a link.
    function join() {
        const now = AgendaClock.now;
        const f = target.focusShown ? Events.find(Calendar.today, Calendar.tomorrow, target.focusId) : null;
        const e = f && Fmt.isMeet(f) && f.end.getTime() > now ? f : Events.nextMeet(Calendar.today, Calendar.tomorrow, now, target.answers);
        if (e)
            Calendar.join(e.id);
    }

    // Keys that act at once, whatever the focus.
    readonly property var actions: ({
            [Qt.Key_J]: () => join(),
            [Qt.Key_N]: () => Calendar.newEvent(),
            [Qt.Key_A]: () => Calendar.openApp()
        })

    // Returns whether the key was the card's.
    function key(k, modifiers, deck) {
        if (modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return false;
        if (k === Qt.Key_Down || k === Qt.Key_Up) {
            move(k === Qt.Key_Down ? 1 : -1);
            return true;
        }
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (target.focusShown && target.focusId !== "")
                target.toggle(target.focusId);
            return true;
        }
        if (k === Qt.Key_Escape && deck) {
            deck.pressEscape();
            return true;
        }
        const act = actions[k];
        if (act)
            act();
        return act !== undefined;
    }
}
