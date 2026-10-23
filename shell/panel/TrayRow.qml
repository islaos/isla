pragma ComponentBehavior: Bound

// The panel's tray row: one icon button per tray app, opening its window or menu.
import QtQuick
import Quickshell.Widgets
import qs.panel.hub
import qs.services.desktop
import qs.services.state
import qs.services.system

// The tray apps on an inset pill. A left click raises the app's window, a
// middle click is the app's secondary action, a right click toggles its
// menu. The owner shows the menu (`showMenuRequested`, `toggleMenuRequested`)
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
    signal toggleMenuRequested(var item)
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

            delegate: Item {
                id: trayItem

                required property var modelData
                required property int index

                width: 30
                height: 30
                visible: index < tray.shown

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
                            tray.activate(trayItem.index);
                    }
                }

                HubRing {
                    shown: tray.focusIndex === trayItem.index
                    cornerRadius: 15
                }

                Accessible.role: Accessible.Button
                Accessible.name: modelData.tooltipTitle || modelData.title || modelData.id
            }
        }

        Rectangle {
            id: more

            width: 30
            height: 30
            radius: 15
            visible: tray.hidden.length > 0
            color: moreMouse.containsMouse ? Theme.fillHover : "transparent"

            Accessible.role: Accessible.Button
            Accessible.name: tray.hidden.length + " more tray apps"

            Text {
                anchors.centerIn: parent
                text: "+" + tray.hidden.length
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                font.features: { "tnum": 1 }
                color: Theme.inkDim
                renderType: Theme.textRendering
            }

            MouseArea {
                id: moreMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: tray.moreRequested(more)
            }

            HubRing {
                shown: tray.focusIndex === tray.shown
                cornerRadius: 15
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        visible: tray.count === 0
        text: "No tray apps running"
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
