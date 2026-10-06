// One launcher result row: icon, name, detail and the Enter hint on the selected one.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services.state
import qs.ui

Item {
    id: row

    required property var modelData
    required property int index
    property bool current: false

    // Real pointer motion over the row, and a click on it.
    signal hovered
    signal clicked

    // Already has a window: Enter will switch to it.
    Rectangle {
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 5
        height: 5
        radius: 2.5
        color: Theme.accent
        visible: row.modelData.open
    }

    IconImage {
        id: icon

        readonly property var app: row.modelData.app

        x: 16
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 28
        // Rasterized at the interface size, sharp under the island's scale.
        backer.sourceSize.width: actualSize * Theme.ui
        backer.sourceSize.height: actualSize * Theme.ui
        visible: source.toString() !== ""
        source: app === null ? Quickshell.iconPath(row.modelData.entry.icon, "application-x-executable") : app.iconSource
        asynchronous: true
    }

    // An island app the icon theme lacks: its glyph on the
    // island's fill, the size of an icon.
    Rectangle {
        anchors.fill: icon
        radius: width / 2
        color: Theme.fill
        visible: icon.app !== null && icon.app.iconSource === ""

        Glyph {
            anchors.centerIn: parent
            size: 16
            text: icon.app !== null ? icon.app.glyph : ""
        }
    }

    Text {
        id: name

        x: icon.x + icon.width + 12
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, action.x - x - 12)
        elide: Text.ElideRight
        text: row.modelData.name
        font.family: Theme.font
        font.pixelSize: Theme.fs(15)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Text {
        x: name.x + name.width + 10
        anchors.baseline: name.baseline
        width: Math.max(0, action.x - x - 12)
        elide: Text.ElideRight
        text: row.modelData.detail
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: row.current ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }

    Row {
        id: action

        x: parent.width - width - 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        opacity: row.current ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: row.modelData.app !== null ? "Open in the island" : row.modelData.open ? "Switch to window" : "Open"
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            color: Theme.ink
            text: Theme.glyph.enter
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // Only real pointer motion selects, so a list scrolling
        // under a resting cursor doesn't steal the selection.
        onPositionChanged: row.hovered()
        onClicked: row.clicked()
    }
}
