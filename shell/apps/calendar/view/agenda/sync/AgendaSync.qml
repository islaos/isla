pragma ComponentBehavior: Bound
// What rebuilds the agenda: the view's day, a store revision, and a reveal request.
import QtQuick
import qs.apps.calendar

Item {
    id: sync

    required property var list

    Connections {
        target: sync.list.view

        function onRevealed(id) {
            Qt.callLater(sync.list.reveal, id);
        }
        function onDayChanged() {
            sync.list.rebuild(false);
        }
    }
    Connections {
        target: CalendarStore

        function onRevisionChanged() {
            sync.list.rebuild(true);
        }
    }
}
