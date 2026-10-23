// The Home panel activity, Isla's hub: clock, weather, status, the live strip, media, every glance, the apps, tray and tools, and the latest notifications.
import QtQuick
import qs.notifications
import qs.panel.hub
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
        keys.group("apps", IslaState.apps.length, apps.cols, i => apps.activate(i)),
        keys.group("tray", tray.stops + tools.count, tray.stops + tools.count, i => i < tray.stops ? tray.activate(i) : tools.activate(i - tray.stops)),
        keys.group("notifications", menuItem === null ? history.count : 0, 1, i => history.activate(i))
    ]

    // The hub as the dev hook reports it (isladevpanel hub).
    function hubState() {
        return {
            open: wanted,
            height: implicitHeight,
            sections: keys.live.map(s => s.name + ":" + s.count),
            focus: keys.focused(),
            live: strip.entries.slice(0, strip.shown).map(e => e.key),
            glances: grid.names,
            apps: apps.cols,
            notifications: history.rows
        };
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

    Connections {
        target: expanded.deck

        function onClosed(view) {
            keys.reset();
        }
        // A deck layer (quick actions, a bubble card) let go of the keys.
        function onWantsKeyboardChanged() {
            Qt.callLater(expanded.refocus);
        }
    }

    radius: 34
    implicitWidth: 420
    implicitHeight: historyY + (menuItem !== null ? trayMenu.implicitHeight : history.implicitHeight) + gap
    Component.onCompleted: deck.panel = expanded

    HubKeys {
        id: keys

        sections: expanded.sections
        onEscapePressed: expanded.deck.close("esc")
    }

    Reveal {
        shown: expanded.shown
        delay: 70
        x: expanded.pad + 4
        y: expanded.pad
        width: expanded.width - 2 * expanded.pad - 4
        height: 50
        transformOrigin: Item.Left

        PanelHeader {
            anchors.verticalCenter: parent.verticalCenter
            statusHovered: buttons.hovered
            statusCaption: buttons.caption
        }
    }

    Reveal {
        shown: expanded.shown
        delay: 110
        anchors.right: parent.right
        anchors.rightMargin: expanded.pad
        y: expanded.pad + 5
        width: buttons.implicitWidth
        height: 40
        transformOrigin: Item.Right

        StatusButtons {
            id: buttons

            focusIndex: keys.indexIn("status")
            onPageRequested: page => expanded.deck.hub.run(() => ControlCenter.open(expanded.deck, page))
        }
    }

    HubSection {
        shown: expanded.shown && strip.count > 0
        delay: 120
        y: expanded.liveY
        height: strip.implicitHeight

        HubLive {
            id: strip

            anchors.fill: parent
            deck: expanded.deck
            screenName: expanded.screenName
            live: parent.visible
            focusIndex: keys.indexIn("live")
        }
    }

    HubSection {
        shown: expanded.shown && expanded.hasMedia
        delay: 140
        y: expanded.mediaY
        height: media.implicitHeight

        MediaCard {
            id: media

            anchors.fill: parent
            live: expanded.shown
        }
        HubRing {
            shown: keys.indexIn("media") === 0
            cornerRadius: 22
        }
    }

    HubSection {
        shown: expanded.shown && grid.count > 0
        delay: 150
        y: expanded.gridY
        height: grid.implicitHeight

        HubGrid {
            id: grid

            anchors.fill: parent
            deck: expanded.deck
            screenName: expanded.screenName
            live: parent.visible
            focusIndex: keys.indexIn("glances")
        }
    }

    HubSection {
        shown: expanded.shown
        delay: 160
        y: expanded.appsY
        height: apps.implicitHeight

        AppGrid {
            id: apps

            anchors.fill: parent
            screenName: expanded.screenName
            focusIndex: keys.indexIn("apps")
            onMenuRequested: (app, button) => appMenu.showApp(app, button)
        }
    }

    HubSection {
        shown: expanded.shown
        delay: 170
        y: expanded.trayY
        height: 40

        TrayRow {
            id: tray

            anchors.fill: parent
            room: width - tools.width - 16
            menuItem: expanded.menuItem
            focusIndex: keys.indexIn("tray")
            onShowMenuRequested: item => expanded.showMenu(item)
            onToggleMenuRequested: item => expanded.toggleMenu(item)
            onMoreRequested: button => appMenu.showTray(tray, button)
        }
        PanelTools {
            id: tools

            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            screenName: expanded.screenName
            tipSpan: parent.width - 8
            focusIndex: Math.max(-1, keys.indexIn("tray") - tray.stops)
        }
    }

    HubSection {
        shown: expanded.shown && expanded.menuItem === null
        delay: 200
        y: expanded.historyY
        height: history.implicitHeight

        NotificationHistory {
            id: history

            anchors.fill: parent
            hold: expanded.shown
            // The latest 2; 1 when the apps wrap to a second row (9 or
            // more), so the busiest panel stays under 640 px.
            maxRows: apps.rows > 1 ? 1 : 2
            screenName: expanded.screenName
            focusIndex: keys.indexIn("notifications")
        }
    }

    HubSection {
        shown: expanded.shown && expanded.menuItem !== null
        delay: 40
        y: expanded.historyY
        height: trayMenu.implicitHeight
        transformOrigin: Item.Top

        TrayMenu {
            id: trayMenu

            anchors.fill: parent
            item: expanded.menuItem
            focus: true
            onClosed: expanded.closeMenu()
            Keys.onEscapePressed: back()
        }
    }

    // The apps' and the tray's menu, over the whole panel.
    HubMenu {
        id: appMenu

        onClosed: expanded.refocus()
    }

    // An inset section: full width less 12 each side, settling from 0.97.
    // (An inline component cannot see this file's ids: the width is its
    // parent's, the panel.)
    component HubSection: Reveal {
        x: 12
        width: parent ? parent.width - 24 : 0
        fromScale: 0.97
    }
}
