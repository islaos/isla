pragma ComponentBehavior: Bound

// Session's signals into the countdown card: a new deadline restarts it, an error stops the ring and asks the window for the keyboard again.
import QtQuick
import qs.services.power

Connections {
    id: events

    required property var view
    required property var ring
    required property var keys

    target: Session

    function onDeadlineChanged() {
        if (events.view.shown)
            events.view.start();
    }

    function onErrorChanged() {
        if (Session.error === "" || !events.view.shown)
            return;
        events.ring.stop();
        events.view.regrab = true;
        Qt.callLater(() => {
            events.view.regrab = false;
            events.keys.reset();
            events.keys.forceActiveFocus();
        });
    }
}
