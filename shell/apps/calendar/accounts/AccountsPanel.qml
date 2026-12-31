pragma ComponentBehavior: Bound

// "Calendars and accounts": every connected account with its calendars (show, colour), state, default and menu; other GNOME accounts; connect another.
import QtQuick
import Quickshell
import qs.services.state
import qs.ui
import qs.apps.calendar
import qs.apps.calendar.accounts.panel
import qs.apps.calendar.accounts.sheet
import qs.ui.scroll
import "accounts.js" as Rules
import "panel-actions.js" as Actions

// Two homes: the app's "calendars" popover (`view` set, 360 wide, its own
// #1c1c1c surface, the disconnect sheet through view.sheet) and an island
// card of its own (no view, 420, the host's black shape, its own sheet
// layer). navigate(target, accountId) asks the host for another card:
// "blocked", "ics", or "connect" (the re-auth wait, island only).
FocusScope {
    id: panel

    property bool shown: true
    property int panelWidth: 360
    property var view: null
    readonly property bool inApp: view !== null
    property string picking: ""
    property string menuFor: ""
    property bool defMenu: false
    property bool waiting: false
    property string added: ""
    property string seen: ""
    property string confirming: ""
    readonly property var accounts: CalendarStore.accounts || []
    readonly property var connected: accounts.filter(a => a.connected)
    readonly property var defaultAccount: connected.find(a => a.isDefault && Rules.usable(a)) || connected.find(a => Rules.usable(a)) || null
    readonly property real padX: inApp ? 10 : 18
    readonly property real padTop: inApp ? 10 : 18
    readonly property real padBottom: inApp ? 8 : 14
    readonly property real reach: body.reach
    readonly property real fullHeight: Math.max(body.implicitHeight, reach) + padTop + padBottom

    signal done
    signal navigate(string target, string accountId)

    function toggleCal(calendarId) {
        Actions.toggleCal(CalendarStore, calendarId);
    }

    function openPicker(calendarId) {
        picking = picking === calendarId ? "" : calendarId;
        menuFor = "";
        defMenu = false;
    }

    function pick(calendarId, color) {
        CalendarStore.setCalendarColor(calendarId, color);
    }

    function menu(accountId) {
        menuFor = menuFor === accountId ? "" : accountId;
        picking = "";
        defMenu = false;
    }

    function fix(a) {
        Actions.fix(panel, CalendarStore, a);
    }

    function setDefault(accountId) {
        Actions.setDefault(panel, CalendarStore, accountId);
    }

    function menuAction(a, what) {
        Actions.menuAction(panel, CalendarStore, a, what);
    }

    function confirmDisconnect(accountId) {
        Actions.confirmDisconnect(panel, accountId);
    }

    function addAnother() {
        seen = accounts.map(a => a.id).join(",");
        waiting = true;
        CalendarStore.openPanel("");
    }

    function show(accountId) {
        CalendarStore.setConnected(accountId, true);
        added = accountId;
    }

    function accountsMoved() {
        Actions.accountsMoved(panel);
    }

    function dismiss() {
        Actions.dismiss(panel);
    }

    implicitWidth: panelWidth
    implicitHeight: inApp ? Math.min(600, fullHeight) : Math.max(fullHeight, confirming !== "" ? 330 : 0)

    Keys.onEscapePressed: dismiss()

    Connections {
        target: CalendarStore

        function onAccountsChanged() {
            panel.accountsMoved();
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: panel.inApp
        radius: 22
        color: Theme.overlay
        border.width: 1
        border.color: Theme.border
    }

    Reveal {
        anchors.fill: parent
        shown: panel.shown
        delay: panel.inApp ? 0 : 60
        fromScale: 1

        Flickable {
            anchors.fill: parent
            clip: panel.inApp
            interactive: contentHeight > height
            contentHeight: panel.fullHeight
            boundsBehavior: Flickable.StopAtBounds

            PanelBody {
                id: body

                host: panel
            }

            EdgeScroll {}
        }
    }

    IslandSheet {
        anchors.fill: parent
        accountId: panel.confirming
        onClosed: panel.confirming = ""
    }

    Loader {
        active: Quickshell.env("ISLA_DEV") === "1" // i18n: not text
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "accounts";
            item.screen = "";
            item.view = panel;
        }
    }
}
