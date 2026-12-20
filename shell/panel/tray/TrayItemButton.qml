pragma ComponentBehavior: Bound

// One tray app's button in the panel's tray row: icon, hover fill, click routing.
import QtQuick
import Quickshell.Widgets
import qs.panel.hub
import qs.services.desktop
import qs.services.state

Item {
    id: trayItem

    required property var row
    required property var modelData
    required property int index

    width: 30
    height: 30
    visible: index < row.shown

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.fillHover
        opacity: trayMouse.containsMouse || trayItem.row.menuItem === trayItem.modelData ? 1 : 0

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
            else if (event.button === Qt.RightButton)
                trayItem.row.contextRequested(item, trayItem);
            else if (event.button === Qt.LeftButton)
                trayItem.row.activate(trayItem.index);
        }
    }

    HubRing {
        shown: trayItem.row.focusIndex === trayItem.index
        cornerRadius: 15
    }

    Accessible.role: Accessible.Button
    Accessible.name: modelData.tooltipTitle || modelData.title || modelData.id
}
