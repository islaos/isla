// What the calendar app listens to: a request in IslaState, the store's saves and revisions, and the view's layers closing (the keyboard comes back).
import QtQml
import Quickshell
import qs.services.state
import "view/calendar-days.js" as Days

Scope {
    id: watch

    // The CalendarView (Activity): shown, view, takeRequest(), refocus().
    required property var app

    Connections {
        target: IslaState

        function onCalendarRequestChanged() {
            watch.app.takeRequest();
        }
    }
    Connections {
        target: CalendarStore
        enabled: watch.app.shown

        function onSaved(text) {
            watch.app.view.toast(text);
        }
        function onRevisionChanged() {
            const v = watch.app.view;
            if (v.selectedId !== "" && !CalendarStore.find(v.selectedId))
                v.selectedId = "";
            if (v.selectedId === "" && v.mode === "agenda" && !v.searching && v.pane === "detail")
                v.selectedId = v.defaultSelection();
        }
    }
    Connections {
        target: watch.app.view

        function onSheetChanged() {
            if (watch.app.view.sheet === "")
                watch.app.refocus();
        }
        function onPopoverChanged() {
            if (watch.app.view.popover === "")
                watch.app.refocus();
        }
        function onSearchOpenChanged() {
            if (!watch.app.view.searchOpen)
                watch.app.refocus();
        }
        function onPaneChanged() {
            if (watch.app.view.pane === "detail")
                watch.app.refocus();
        }
        function onDayChanged() {
            const d = watch.app.view.day;
            CalendarStore.widen(Days.addDays(Days.monthStart(d), -7), Days.addDays(Days.monthStart(d, 1), 35));
        }
    }
}
