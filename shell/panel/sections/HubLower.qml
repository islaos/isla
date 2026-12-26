// The hub's footer: the tray with the tools, and the open tray menu under them.
import QtQuick
import qs.panel
import qs.panel.home.edit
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
    property alias trayMenu: trayMenu

    anchors.fill: parent

    property alias editBar: bar

    HubSection {
        shown: part.panel.shown && part.panel.edit.editing
        delay: 40
        x: 16
        width: parent.width - 32
        y: part.panel.footY
        height: 76

        EditBar {
            id: bar

            anchors.fill: parent
            edit: part.panel.edit
        }
    }

    HubSection {
        shown: part.panel.shown && !part.panel.edit.editing
        delay: 170
        y: part.panel.footY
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
            onEditRequested: part.panel.edit.enter("")
            tipSpan: parent.width - 8
            focusIndex: Math.max(-1, part.panel.keys.indexIn("tray") - tray.stops)
        }
    }

    HubSection {
        shown: part.panel.shown && part.panel.menuItem !== null
        delay: 40
        y: part.panel.footY + 40 + part.panel.gap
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
