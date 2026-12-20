// The Home panel activity, Isla's hub: clock, weather, status, the live strip, media, every glance, the apps, tray and tools, and the latest notifications.
import QtQuick
import qs.notifications.undo
import qs.notifications
import qs.panel.hub
import qs.panel.sections
import qs.pill
import qs.services.island
import qs.services.system
import qs.services.state
import qs.ui

// The panel a click on Home (or Super+I) opens. The time grows where the
// compact clock sat in spirit, with the weather beside it; the status trio
// becomes buttons into the Control center, each at its page. Below, inset
// sections concentric with the pill stack up: what is live or just
// arrived (a call, agents at work, a running timer, a notification), what
// is playing, a tile per glance (the pill only carries what is live), the
// island's own apps, the tray with the tools at its end, and the latest
// notifications.
// A glance tile or live chip opens that glance's card, which closes back
// here. Keys: Tab between sections, arrows inside, Enter opens, Esc closes.
Activity {
    id: expanded

    // This island's deck: whether the panel is open, and where hub
    // components open their glance.
    required property var deck
    // Output this island is on: the app buttons open their view here.
    property string screenName

    // The parts' ids the panel's keys and sizes read.
    property alias buttons: head.buttons
    property alias strip: upper.strip
    property alias media: upper.media
    property alias grid: upper.grid
    property alias apps: upper.apps
    property alias tray: lower.tray
    property alias tools: lower.tools
    property alias history: lower.history
    property alias trayMenu: lower.trayMenu

    readonly property int pad: 16
    readonly property int gap: 12
    readonly property bool hasMedia: Media.active

    readonly property real liveY: pad + 50 + gap
    readonly property real mediaY: liveY + (strip.count > 0 ? strip.implicitHeight + gap : 0)
    readonly property real gridY: mediaY + (hasMedia ? media.implicitHeight + gap : 0)
    readonly property real appsY: gridY + (grid.count > 0 ? grid.implicitHeight + gap : 0)
    readonly property real trayY: appsY + apps.implicitHeight + gap
    readonly property real historyY: trayY + 40 + gap

    // The hub's keyboard sections, top to bottom (HubKeys.group).
    readonly property var sections: [
        keys.group("status", 3, 3, i => buttons.activate(i)),
        keys.group("live", strip.shown, strip.shown, i => strip.activate(i)),
        keys.group("media", hasMedia ? 1 : 0, 1, () => deck.hub.open(grid.entryFor("media"))),
        keys.group("glances", grid.count, grid.cols, i => grid.activate(i)),
        keys.group("apps", apps.count, apps.cols, i => apps.activate(i)),
        keys.group("tray", tray.stops + tools.count, tray.stops + tools.count, i => i < tray.stops ? tray.activate(i) : tools.activate(i - tray.stops)),
        keys.group("notifications", menuItem === null ? history.count : 0, 1, i => history.activate(i))
    ]

    function hubState() {
        return link.report();
    }

    // The tray item whose menu the panel shows in place of the history,
    // drawn by the island (TrayMenu) instead of the app's toolkit.
    property var menuItem: null

    function showMenu(item) {
        menuItem = item;
        trayMenu.forceActiveFocus();
    }

    function toggleMenu(item) {
        if (menuItem === item)
            closeMenu();
        else
            showMenu(item);
    }

    function closeMenu() {
        menuItem = null;
        keys.forceActiveFocus();
    }

    name: "expanded"
    priority: 50
    // A keyboard activity like the launcher: Esc and a click outside the
    // island close it (an open tray menu first).
    wanted: deck.openView === "panel"
    keyboard: wanted
    onDismissRequested: {
        menuItem = null;
        deck.close("outside");
    }
    onWantedChanged: if (!wanted)
        appMenu.close()
    // The hub's keys start fresh whenever the island closes (closed()
    // fires only then, not for a view the panel opened and gets back
    // from), so back from a card the focus is where it was. Taken after
    // the morph's own focus handling, as the edit row does.
    onShownChanged: if (shown)
        Qt.callLater(refocus)

    // The keys go to whatever is on top: the tray menu, the open pop-up
    // menu (which holds them itself), else the hub.
    function refocus() {
        if (!shown || deck.wantsKeyboard)
            return;
        if (menuItem !== null)
            trayMenu.forceActiveFocus();
        else if (!appMenu.open)
            keys.forceActiveFocus();
    }

    radius: 34
    implicitWidth: 420
    implicitHeight: historyY + (menuItem !== null ? trayMenu.implicitHeight : history.implicitHeight) + gap + toast.room
    Component.onCompleted: deck.panel = expanded

    property alias keys: keys
    property alias appMenu: appMenu
    property alias toast: toast

    HubLink {
        id: link

        panel: expanded
    }

    HubKeys {
        id: keys

        sections: expanded.sections
        onEscapePressed: expanded.deck.close("esc")
    }

    HubHeadRow {
        id: head

        panel: expanded
    }

    HubUpper {
        id: upper

        panel: expanded
    }

    HubLower {
        id: lower

        panel: expanded
    }

    // Confirms what the panel just did, at its foot, over everything.
    UndoToast {
        id: toast

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
    }

    // The apps' and the tray's menu, over the whole panel.
    HubMenu {
        id: appMenu

        screenName: expanded.screenName

        onClosed: expanded.refocus()
    }
}
