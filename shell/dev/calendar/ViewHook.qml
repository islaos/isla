// Dev only: registers a calendar item (the app's ViewState, a card, a panel) under a name so `isladevcalendar` can call its functions.
import QtQuick
import qs.dev.calendar

// The calendar views load it with a dev-only Loader (ISLA_DEV=1), e.g.
//   Loader { active: Quickshell.env("ISLA_DEV") === "1"
//            source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
//            onLoaded: { item.name = "accounts"; item.view = root; item.screen = screenName } }
// `name` defaults to "view" (CalendarView's ViewState). It registers once
// `view` is set and leaves the registry when destroyed.
QtObject {
    id: hook

    property string name: "view"
    property string screen: ""
    property var view: null
    property var held: null

    function drop(): void {
        if (held)
            DevRegistry.unregister(held.name, held.screen, held.view);
        held = null;
    }

    function sync(): void {
        drop();
        if (!view)
            return;
        DevRegistry.register(name, screen, view);
        held = {
            name: name,
            screen: screen,
            view: view
        };
    }

    onViewChanged: sync()
    onNameChanged: sync()
    onScreenChanged: sync()
    Component.onDestruction: drop()
}
