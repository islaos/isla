// Isla's calendar app: the island grown to 1040x680 with Agenda, Week and Month, search, the detail pane, popovers, sheets and toasts.
import QtQuick
import Quickshell
import qs.apps.calendar.view
import qs.pill
import qs.services.calendar
import qs.services.state
import qs.services.system
import "view/calendar-days.js" as Days

// Opened through IslaState.openCalendar (IPC openCalendar, Super+Shift+C,
// the glance's "Open calendar"); the request it carries (day, mode, event,
// compose, search) is read on open. One ViewState holds what is on screen;
// every part reads it and calls its functions (calendar contract).
Activity {
    id: activity

    required property ShellScreen output
    // The monitor's name and size, kept as they were once it goes away
    // (each reads itself), until the island under this view goes too.
    readonly property string outputName: output ? output.name : outputName
    readonly property int outputWidth: output ? output.width : outputWidth
    readonly property int outputHeight: output ? output.height : outputHeight

    readonly property int baseWidth: 1040
    readonly property int baseHeight: 680
    // Like FilesView: the monitor's height (never below 0.85), still fitting it under the interface size (Theme.ui).
    property real factor: Math.min(Math.max(0.85, outputHeight / 1440), outputWidth * 0.9 / Theme.ui / baseWidth, outputHeight * 0.85 / Theme.ui / baseHeight)

    readonly property ViewState view: ViewState {
        onToastRequested: (text, actionLabel, action) => overlays.toast(text, actionLabel, action)
        onKeysRequested: activity.refocus()
    }
    readonly property ViewKeys keys: ViewKeys {
        view: activity.view
        main: frame.main
        overlays: overlays
        typing: activity.typing
        onCloseWanted: IslaState.closeCalendar()
    }
    // A text field has the keyboard: shortcuts stay off.
    readonly property var focusItem: scope.Window.activeFocusItem
    readonly property bool typing: {
        const item = focusItem;
        return !!item && item.cursorPosition !== undefined && item.readOnly !== true;
    }

    name: "calendar"
    priority: 95
    keyboard: true
    canKeepOpen: true
    radius: 28
    wanted: IslaState.calendarScreen === outputName
    implicitWidth: Math.round(baseWidth * factor)
    implicitHeight: Math.round(baseHeight * factor)
    onDismissRequested: IslaState.closeCalendar()

    // Back from under the share picker it stays as it was: only a fresh
    // open resets.
    onShownChanged: {
        if (!shown)
            return;
        CalendarStore.start();
        if (!shownBefore)
            reset();
        takeRequest();
        refocus();
    }

    // A fresh app on every open: today in the agenda, the next event selected.
    function reset() {
        view.closeSheet();
        view.closePopover();
        view.closeSearch(true);
        view.pane = "detail";
        view.draft = null;
        view.mode = "agenda";
        view.cursorShown = false;
        view.day = Days.dayOf(Clock.now);
        view.monthCursor = view.day;
        view.selectedId = view.defaultSelection();
        view.cursorId = view.selectedId;
    }

    // IslaState.calendarRequest: { day, mode, eventId, compose, search }, read once.
    function takeRequest() {
        const r = IslaState.calendarRequest;
        if (!shown || !r || IslaState.calendarScreen !== outputName)
            return;
        IslaState.calendarRequest = null;
        if (r.mode)
            view.setMode(r.mode);
        if (r.day)
            view.setDay(r.day);
        if (r.eventId)
            view.open(r.eventId);
        if (r.search)
            view.openSearch(r.search);
        if (r.compose)
            view.compose(r.compose);
    }

    // Hidden (a save landing after the app closed changes the pane): no-op.
    function refocus() {
        Qt.callLater(() => {
            if (activity.shown && activity.view.sheet === "" && !activity.view.searching)
                scope.forceActiveFocus();
        });
    }

    // Shows the island card an account problem needs (BlockedCard, ConnectCard): the app gives way.
    function islandCard(action) {
        IslaState.closeCalendar();
        Calendar.resolve(action);
    }

    function fix(account) {
        if (account.state === "reauth")
            CalendarStore.openPanel(account.id);
        else
            islandCard("options");
    }

    Connections {
        target: IslaState

        function onCalendarRequestChanged() {
            activity.takeRequest();
        }
    }
    Connections {
        target: CalendarStore
        enabled: activity.shown

        function onSaved(text) {
            activity.view.toast(text);
        }
        function onRevisionChanged() {
            const v = activity.view;
            if (v.selectedId !== "" && !CalendarStore.find(v.selectedId))
                v.selectedId = "";
            if (v.selectedId === "" && v.mode === "agenda" && !v.searching && v.pane === "detail")
                v.selectedId = v.defaultSelection();
        }
    }
    Connections {
        target: activity.view

        function onSheetChanged() {
            if (activity.view.sheet === "")
                activity.refocus();
        }
        function onPopoverChanged() {
            if (activity.view.popover === "")
                activity.refocus();
        }
        function onSearchOpenChanged() {
            if (!activity.view.searchOpen)
                activity.refocus();
        }
        function onPaneChanged() {
            if (activity.view.pane === "detail")
                activity.refocus();
        }
        function onDayChanged() {
            const d = activity.view.day;
            CalendarStore.widen(Days.addDays(Days.monthStart(d), -7), Days.addDays(Days.monthStart(d, 1), 35));
        }
    }

    // Holds the keyboard for the app; text fields inside pass on what they do not use.
    FocusScope {
        id: scope

        anchors.fill: parent
        focus: true
        Keys.onPressed: event => event.accepted = activity.keys.handleKey(event)

        AppFrame {
            id: frame

            x: 10
            y: 6
            width: parent.width - 20
            height: parent.height - y - 10
            shown: activity.shown
            view: activity.view
            keys: activity.keys
            onConnectWanted: activity.islandCard("connect")
            onFixWanted: account => activity.fix(account)
        }

        // Fades with the frame, so an open sheet or popover leaves with
        // the app instead of staying whole until the island clips it.
        AppOverlays {
            id: overlays

            anchors.fill: parent
            opacity: frame.progress
            view: activity.view
            onAccountsNavigate: target => activity.islandCard(target === "connect" ? "connect" : "options")
        }
    }

    // Dev only (ISLA_DEV=1): the scene runner's handle on this view.
    Loader {
        active: Quickshell.env("ISLA_DEV") === "1"
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.view = activity.view;
            item.screen = activity.outputName;
        }
    }
}
