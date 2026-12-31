pragma ComponentBehavior: Bound

// The panel's tray row: one icon button per tray app, opening its window or menu.
import QtQuick
import qs.panel.hub
import qs.panel.tray
import qs.services.desktop
import qs.services.state
import qs.services.system

// The tray apps on an inset pill. A left click raises the app's window, a
// middle click is the app's secondary action, a right click opens its
// context menu (`contextRequested`: Open, Quit). The owner shows the app's
// own menu (`showMenuRequested`)
// and tells the row which item's menu is open (`menuItem`) to highlight it.
// The panel's tools sit at the row's other end: `room` is the width the
// tray apps may use, and those that do not fit hide behind a "+N" button
// (`moreRequested`, the owner lists them in a menu). `focusIndex` is the
// stop the hub's keyboard focus is on (-1 none): the shown apps, then
// "+N"; activate(i) is a left click there.
Item {
    id: tray

    property var menuItem: null
    property int focusIndex: -1
    property real room: width
    readonly property var items: SystemStatus.trayItems
    readonly property int count: items.length
    // 30 px buttons 2 apart from x 8; "+N" takes one more slot.
    readonly property int fits: Math.max(0, Math.floor((room - 8 + 2) / 32))
    readonly property int shown: count <= fits ? count : Math.max(0, fits - 1)
    readonly property var hidden: items.slice(shown)
    // The keyboard stops: the shown apps and "+N".
    readonly property int stops: shown + (hidden.length > 0 ? 1 : 0)

    signal showMenuRequested(var item)
    // A right click: the owner shows the item's context menu under `button`.
    signal contextRequested(var item, Item button)
    // "+N": the owner shows `hidden` in a menu under `button`.
    signal moreRequested(Item button)

    function activate(i) {
        if (i === shown && hidden.length > 0) {
            moreRequested(more);
            return;
        }
        if (items[i])
            open(items[i]);
    }

    // Raises the app's window, else shows its menu.
    function open(item) {
        Windows.activateTrayItem(item, () => tray.showMenuRequested(item));
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.raised
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Repeater {
            model: tray.items

            delegate: TrayItemButton {
                row: tray
            }
        }

        TrayMoreButton {
            id: more

            row: tray
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        visible: tray.count === 0
        text: qsTrId("panel.trayRow.noTrayAppsRunning")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
