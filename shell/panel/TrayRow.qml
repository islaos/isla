pragma ComponentBehavior: Bound

// The hover panel's tray row: one icon button per tray app, opening its window or menu.
import QtQuick
import Quickshell.Widgets
import qs.services.desktop
import qs.services.state
import qs.services.system

// The tray apps on an inset pill. A left click raises the app's window, a
// middle click is the app's secondary action, a right click toggles its
// menu. The owner shows the menu (`showMenuRequested`, `toggleMenuRequested`)
// and tells the row which item's menu is open (`menuItem`) to highlight it.
Item {
    id: tray

    property var menuItem: null

    signal showMenuRequested(var item)
    signal toggleMenuRequested(var item)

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
            model: SystemStatus.trayItems

            delegate: Item {
                id: trayItem

                required property var modelData

                width: 30
                height: 30

                // A left click on an app without a window to raise
                // falls back to its menu.
                function openMenu() {
                    tray.showMenuRequested(trayItem.modelData);
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.fillHover
                    opacity: trayMouse.containsMouse || tray.menuItem === trayItem.modelData ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 120
                        }
                    }
                }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 18
                    // Rasterized at the interface size, sharp under the island's scale.
                    backer.sourceSize.width: actualSize * Theme.ui
                    backer.sourceSize.height: actualSize * Theme.ui
                    source: AppIcons.tray(trayItem.modelData)
                    asynchronous: true
                }

                MouseArea {
                    id: trayMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: event => {
                        const item = trayItem.modelData;
                        if (event.button === Qt.MiddleButton)
                            item.secondaryActivate();
                        else if (event.button === Qt.RightButton && item.hasMenu)
                            tray.toggleMenuRequested(item);
                        else if (event.button === Qt.LeftButton)
                            Windows.activateTrayItem(item, () => trayItem.openMenu());
                    }
                }

                Accessible.role: Accessible.Button
                Accessible.name: modelData.tooltipTitle || modelData.title || modelData.id
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        visible: SystemStatus.trayItems.length === 0
        text: "No tray apps running"
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
