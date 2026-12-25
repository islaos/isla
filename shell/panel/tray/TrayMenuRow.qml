// One row of the island-drawn tray menu: glyph or app icon, label, a trailing check, radio dot or drill-in chevron.
import QtQuick
import Quickshell.Widgets
import qs.services.state
import qs.ui

Item {
    id: menuRow

    property var entry: null
    property string label
    property string icon
    property string glyph
    property bool bold: false
    property bool checked: false
    property bool radio: false
    property bool drillIn: false

    signal clicked

    width: parent ? parent.width : 0
    opacity: enabled ? 1 : 0.4

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: Theme.fillHover
        opacity: rowMouse.containsMouse && menuRow.enabled ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 100
            }
        }
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: trailing.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Glyph {
            visible: menuRow.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: Theme.inkDim
            text: menuRow.glyph
        }

        IconImage {
            visible: menuRow.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 16
            // Rasterized at the interface size, sharp under the island's scale.
            backer.sourceSize.width: actualSize * Theme.ui
            backer.sourceSize.height: actualSize * Theme.ui
            source: menuRow.icon
            asynchronous: true
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x
            text: menuRow.label
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: menuRow.bold ? Font.Bold : Font.Normal
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }

    Glyph {
        id: trailing

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        size: 15
        visible: text !== ""
        color: menuRow.checked ? Theme.accent : Theme.inkFaint
        // nf-md-check / circle_medium / chevron_right
        text: menuRow.checked ? (menuRow.radio ? String.fromCodePoint(0xF09DE) : String.fromCodePoint(0xF012C)) : menuRow.drillIn ? String.fromCodePoint(0xF0142) : ""
    }

    MouseArea {
        id: rowMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: menuRow.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (menuRow.enabled)
            menuRow.clicked()
    }
}
