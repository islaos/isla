// The hub's lower sections: the tray with the tools, the latest notifications or the open tray menu.
import QtQuick
import qs.panel
import qs.notifications
import qs.notifications.undo
import qs.panel.hub
import qs.pill
import qs.services.system
import qs.ui

// Laid over the whole panel; `panel` is the hub that owns the state, the keys and the menus.
Item {
    id: part

    required property var panel
    property alias tray: tray
    property alias tools: tools
    property alias history: history
    property alias trayMenu: trayMenu

    anchors.fill: parent

    HubSection {
        shown: part.panel.shown
        delay: 170
        y: part.panel.trayY
        height: 40

        TrayRow {
            id: tray

            anchors.fill: parent
            room: width - tools.width - 16
            menuItem: part.panel.menuItem
            focusIndex: part.panel.keys.indexIn("tray")
            onShowMenuRequested: item => part.panel.showMenu(item)
            onContextRequested: (item, button) => part.panel.appMenu.showTrayItem(tray, item, button)
            onMoreRequested: button => part.panel.appMenu.showTray(tray, button)
        }
        PanelTools {
            id: tools

            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            screenName: part.panel.screenName
            tipSpan: parent.width - 8
            focusIndex: Math.max(-1, part.panel.keys.indexIn("tray") - tray.stops)
        }
    }

    HubSection {
        shown: part.panel.shown && part.panel.menuItem === null
        delay: 200
        y: part.panel.historyY
        height: history.implicitHeight

        NotificationHistory {
            id: history

            anchors.fill: parent
            hold: part.panel.shown
            // The latest 2; 1 when the apps wrap to a second row (9 or
            // more), so the busiest panel stays under 640 px.
            maxRows: part.panel.apps.rows > 1 ? 1 : 2
            screenName: part.panel.screenName
            focusIndex: part.panel.keys.indexIn("notifications")
            onMenuRequested: (n, row, x, y) => part.panel.appMenu.showNote(n, row, x, y)
            onCleared: ToastBus.show(part.panel.screenName, "History cleared", "Undo", NotificationCenter.clearing.undo)
        }
    }

    HubSection {
        shown: part.panel.shown && part.panel.menuItem !== null
        delay: 40
        y: part.panel.historyY
        height: trayMenu.implicitHeight
        transformOrigin: Item.Top

        TrayMenu {
            id: trayMenu

            anchors.fill: parent
            item: part.panel.menuItem
            focus: true
            onClosed: part.panel.closeMenu()
            Keys.onEscapePressed: back()
        }
    }

}
