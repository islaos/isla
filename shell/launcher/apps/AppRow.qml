// One app result in the launcher: icon, name over its detail, and what Enter does on the selected one.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF slice 12 "Results": 52 high, the 28 px icon where a row's glyph
// slot is, so the text starts at 48 like a system result's; name 14 bold
// over the detail 12 dim. The list draws the selected fill; a 4 px accent
// dot at the left edge marks an app that already has a window.
Item {
    id: row

    required property var modelData
    property bool current: false

    // Real pointer motion over the row, and a click on it.
    signal hovered
    signal clicked
    // A right click, at (`x`, `y`) in the row.
    signal menuRequested(real x, real y)

    // Already has a window: Enter will switch to it.
    Rectangle {
        x: 2
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: 4
        radius: 2
        color: Theme.accent
        visible: row.modelData.open
    }

    IconImage {
        id: icon

        readonly property var app: row.modelData.app

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 28
        // Rasterized at the interface size, sharp under the island's scale.
        backer.sourceSize.width: actualSize * Theme.ui
        backer.sourceSize.height: actualSize * Theme.ui
        visible: source.toString() !== ""
        source: app === null ? Quickshell.iconPath(row.modelData.entry.icon, "application-x-executable") : app.iconSource
        asynchronous: true
    }

    // An island app the icon theme lacks: its glyph on the island's fill,
    // the size of an icon.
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

    Column {
        x: 48
        anchors.verticalCenter: parent.verticalCenter
        width: action.x - 12 - x
        spacing: 4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.modelData.name
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: row.modelData.detail || ""
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: action

        x: parent.width - width - 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        opacity: row.current ? 1 : 0

        Behavior on opacity {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: row.modelData.app !== null && row.modelData.app.desktopEntry === "" ? qsTrId("launcher.appRow.openInTheIsland") : row.modelData.open ? qsTrId("launcher.appRow.switchToWindow") : qsTrId("launcher.appRow.open")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: Theme.inkDim
            text: Theme.glyph.enter
        }
    }

    MotionArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onMoved: row.hovered()
        onClicked: mouse => mouse.button === Qt.RightButton ? row.menuRequested(mouse.x, mouse.y) : row.clicked()
    }
}
