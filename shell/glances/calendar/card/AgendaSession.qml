// The Agenda card's session: open peek, keyboard focus, unfolded lines and answers, the list model it rebuilds, and the card's keys.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.calendar
import "agenda-model.js" as Model
import "../widgets/fmt.js" as Fmt

// The model rebuilds only when its signature changes (a countdown minute,
// the past/now boundary) or the data or the session state does, so rows keep
// their hover and the Join pulse runs on between rebuilds.
QtObject {
    id: session

    property string openId: ""
    property string focusId: ""
    property bool focusShown: false
    property bool pastOpen: false
    property bool laterOpen: false
    property bool tomorrowOpen: false
    // Answers given in this card: { eventId: response }.
    property var answers: ({})
    property var view: ({
            items: [],
            order: []
        })
    property string sig: ""

    readonly property bool loading: Calendar.status === "loading"

    // A row to keep inside the scrolled list; `later` after the list re-lays out.
    signal revealRequested(string id, bool later)

    function refresh(force) {
        const p = {
            today: Calendar.today,
            tomorrow: Calendar.tomorrow,
            now: AgendaClock.now,
            loading: loading,
            open: openId,
            pastOpen: pastOpen,
            laterOpen: laterOpen,
            tomorrowOpen: tomorrowOpen,
            answers: answers
        };
        const key = Model.signature(p);
        if (!force && key === sig)
            return;
        sig = key;
        view = Model.build(p);
    }

    function reset() {
        openId = "";
        focusId = "";
        focusShown = false;
        pastOpen = false;
        laterOpen = false;
        tomorrowOpen = false;
        answers = {};
        refresh(true);
    }

    // One peek open at a time; the row clicked is where the arrows go on from.
    function toggle(id) {
        openId = openId === id ? "" : id;
        focusId = id;
        refresh(true);
        if (openId !== "")
            revealRequested(id, true);
    }

    // "past" (N earlier), "later" (+N later), "tomorrow" (+N tomorrow).
    function unfold(which) {
        if (which === "past")
            pastOpen = true;
        else if (which === "later")
            laterOpen = true;
        else if (which === "tomorrow")
            tomorrowOpen = true;
        refresh(true);
    }

    function answer(id, response) {
        const a = Object.assign({}, answers);
        a[id] = response;
        answers = a;
        Calendar.rsvp(id, response);
        refresh(true);
    }

    // Up/Down: starts at the first (or last) row, or moves on from the focused one.
    function move(dir) {
        const order = view.order;
        if (!order.length)
            return;
        const i = order.indexOf(focusId);
        const j = i < 0 ? (dir > 0 ? 0 : order.length - 1) : Math.max(0, Math.min(order.length - 1, i + dir));
        focusShown = true;
        focusId = order[j];
        revealRequested(focusId, false);
    }

    // J: the focused meeting if it has a link and has not ended, else the next one with a link.
    function join() {
        const now = AgendaClock.now;
        const f = focusShown ? Model.find(Calendar.today, Calendar.tomorrow, focusId) : null;
        const e = f && Fmt.isMeet(f) && f.end.getTime() > now ? f : Model.nextMeet(Calendar.today, Calendar.tomorrow, now, answers);
        if (e)
            Calendar.join(e.id);
    }

    // Returns whether the key was the card's.
    function key(k, modifiers, deck) {
        if (modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return false;
        switch (k) {
        case Qt.Key_Down:
        case Qt.Key_Up:
            move(k === Qt.Key_Down ? 1 : -1);
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (focusShown && focusId !== "")
                toggle(focusId);
            return true;
        case Qt.Key_J:
            join();
            return true;
        case Qt.Key_N:
            Calendar.newEvent();
            return true;
        case Qt.Key_A:
            Calendar.openApp();
            return true;
        case Qt.Key_Escape:
            if (!deck)
                return false;
            deck.pressEscape();
            return true;
        }
        return false;
    }

    property Connections calendarWatch: Connections {
        target: Calendar

        function onTodayChanged() {
            session.refresh(true);
        }
        function onTomorrowChanged() {
            session.refresh(true);
        }
        function onStatusChanged() {
            session.refresh(true);
        }
    }

    property Connections clockWatch: Connections {
        target: AgendaClock

        function onNowChanged() {
            session.refresh(false);
        }
    }

    Component.onCompleted: refresh(true)
}
