// The Agenda card's session: open peek, keyboard focus, unfolded lines and answers, the list model it rebuilds, and the card's keys.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.calendar
import "agenda-model.js" as Model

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
