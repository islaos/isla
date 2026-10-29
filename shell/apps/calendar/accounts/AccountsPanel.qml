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
    readonly property real reach: blocks.reach
    readonly property real fullHeight: Math.max(column.implicitHeight, reach) + padTop + padBottom

    signal done
    signal navigate(string target, string accountId)

    function toggleCal(calendarId) {
        const c = CalendarStore.calendar(calendarId);
        const a = c ? CalendarStore.account(c.accountId) : null;
        if (!c || !a)
            return;
        if (a.hidden) {
            CalendarStore.setHidden(a.id, false);
            if (!c.visible)
                CalendarStore.setCalendarVisible(c.id, true);
        } else {
            CalendarStore.setCalendarVisible(c.id, !c.visible);
        }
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
        if (a.state === "reauth") {
            CalendarStore.openPanel(a.id);
            if (!inApp)
                navigate("connect", a.id);
        } else if (a.state === "blocked" || a.state === "ics") {
            navigate(a.state, a.id);
        } else if (a.state === "calendarOff") {
            CalendarStore.openPanel(a.id);
        } else {
            CalendarStore.refresh();
        }
    }

    function setDefault(accountId) {
        menuFor = "";
        defMenu = false;
        CalendarStore.setDefault(accountId);
        const a = CalendarStore.account(accountId);
        if (inApp && a)
            view.toast("New events go to " + a.label);
    }

    function menuAction(a, what) {
        menuFor = "";
        if (what === "default")
            setDefault(a.id);
        else if (what === "reauth" && a.state === "reauth")
            fix(a);
        else if (what === "reauth" || what === "goa")
            CalendarStore.openPanel(a.id);
        else if (what === "disconnect")
            confirmDisconnect(a.id);
    }

    function confirmDisconnect(accountId) {
        menuFor = "";
        if (inApp) {
            view.sheetData = accountId;
            view.sheet = "disconnect";
        } else {
            confirming = accountId;
        }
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

    // A new Google account with its Calendar on joins at once while waiting.
    function accountsMoved() {
        if (!waiting)
            return;
        const known = seen.split(",");
        const fresh = accounts.find(a => known.indexOf(a.id) < 0 && !a.connected && a.state !== "calendarOff");
        if (fresh) {
            waiting = false;
            show(fresh.id);
        }
    }

    function dismiss() {
        if (confirming !== "")
            confirming = "";
        else if (menuFor !== "" || defMenu || picking !== "") {
            menuFor = "";
            defMenu = false;
            picking = "";
        } else
            done();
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

            Column {
                id: column

                x: panel.padX
                y: panel.padTop
                width: panel.width - 2 * panel.padX
                spacing: 10

                PanelTitle {
                    width: parent.width
                    count: panel.connected.length
                    closable: !panel.inApp
                    onClose: panel.done()
                }
                AccountBlocks {
                    id: blocks

                    width: parent.width
                    accounts: panel.connected
                    picking: panel.picking
                    menuFor: panel.menuFor
                    added: panel.added
                    onFix: a => panel.fix(a)
                    onOpenMenu: id => panel.menu(id)
                    onOpenPicker: id => panel.openPicker(id)
                    onToggleCalendar: id => panel.toggleCal(id)
                    onAction: (a, what) => panel.menuAction(a, what)
                }
                AvailableList {
                    width: parent.width
                    accounts: panel.accounts.filter(a => !a.connected)
                    visible: accounts.length > 0 && !panel.waiting
                    onShow: id => panel.show(id)
                    onEnable: id => CalendarStore.openPanel(id)
                }
                PanelFooter {
                    width: parent.width
                    waiting: panel.waiting
                    defaultAccount: panel.defaultAccount
                    choices: panel.connected.filter(a => a.state === "ok")
                    menuOpen: panel.defMenu
                    onAdd: panel.addAnother()
                    onCancel: panel.waiting = false
                    onToggleMenu: {
                        panel.defMenu = !panel.defMenu;
                        panel.menuFor = "";
                    }
                    onSetDefault: id => panel.setDefault(id)
                }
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
        active: Quickshell.env("ISLA_DEV") === "1"
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "accounts";
            item.screen = "";
            item.view = panel;
        }
    }
}
