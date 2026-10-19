// Fills the island's calendar provider (qs.services.calendar, docs/calendar-provider.md) from CalendarStore and answers its actions.
import QtQuick
import Quickshell
import qs.apps.calendar
import qs.services.calendar
import qs.services.state
import qs.services.system
import "../core/dates.js" as Dates

// Calendar.meeting is LiveCalendar's own; everything else is bound here.
// The glances call Calendar's actions, which land on `backend`.
Scope {
    id: bridge

    // LiveCalendar: the live actions.
    required property var live

    // Today's local midnight in ms: changes once a day, not every minute.
    readonly property real day: Dates.dayStart(Clock.now).getTime()

    Binding {
        target: Calendar
        property: "ready"
        value: CalendarStore.active
    }

    Binding {
        target: Calendar
        property: "today"
        value: CalendarStore.revision >= 0 ? CalendarStore.eventsOn(new Date(bridge.day)) : []
    }

    Binding {
        target: Calendar
        property: "tomorrow"
        value: CalendarStore.revision >= 0 ? CalendarStore.eventsOn(Dates.addDays(bridge.day, 1)) : []
    }

    Binding {
        target: Calendar
        property: "status"
        value: CalendarStore.status
    }

    Binding {
        target: Calendar
        property: "notice"
        value: CalendarStore.notice
    }

    Binding {
        target: Calendar
        property: "multiAccount"
        value: CalendarStore.connected.length >= 2
    }

    Binding {
        target: Calendar
        property: "backend"
        value: backend
    }

    QtObject {
        id: backend

        function join(id) {
            bridge.live.join(id);
        }
        function snooze(id, minutes) {
            bridge.live.snooze(id, minutes);
        }
        function decline(id, note) {
            bridge.live.decline(id, note);
        }
        function dismiss(id) {
            bridge.live.dismiss(id);
        }
        function choose(id, note) {
            bridge.live.choose(id, note);
        }
        function late(id, minutes) {
            bridge.live.late(id, minutes);
        }
        function leave(id) {
            bridge.live.leave(id);
        }
        function switchTo(id) {
            bridge.live.switchTo(id);
        }
        function rsvp(id, response) {
            CalendarStore.rsvp(id, response, "", "", null);
        }
        function copyLink(id) {
            CalendarStore.copyLink(id);
        }
        function openMaps(id) {
            CalendarStore.openMaps(id);
        }
        function openInBrowser(id) {
            CalendarStore.openInBrowser(id);
        }
        function openApp() {
            IslaState.openCalendar("", null);
        }
        function openEvent(id) {
            const e = CalendarStore.find(id);
            IslaState.openCalendar("", {
                day: e ? e.start : null,
                eventId: id
            });
        }
        function newEvent() {
            IslaState.openCalendar("", {
                compose: "form"
            });
        }
        // "retry" syncs now, "reauth" opens the account in GOA; "options"
        // and "connect" swap the card's body pill side (BlockedCard,
        // IcsSetup, ConnectCard).
        function resolve(action) {
            const n = CalendarStore.notice;
            if (action === "retry")
                CalendarStore.refresh();
            else if (action === "reauth")
                CalendarStore.openPanel(n ? n.accountId : "");
        }
    }
}
