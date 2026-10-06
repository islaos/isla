// One share picker row: an app icon (or a glyph), a bold title and a dim line under it.
import QtQuick
import Quickshell.Widgets
import qs.services.state
import qs.ui

Rectangle {
    id: row

    property string icon: ""
    // Drawn instead of the icon when there is none (the region row).
    property string glyph: ""
    property string title: ""
    property string detail: ""
    property bool selected: false

    signal picked
    signal shared

    implicitHeight: 44
    radius: 12
    // Selected: the selected row, its text one level up.
    color: selected ? Theme.selected : hover.hovered ? Theme.fill : "transparent"

    Behavior on color {
        ColorAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    IconImage {
        id: image

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 24
        // Rasterized at the interface size, sharp under the island's scale.
        backer.sourceSize.width: actualSize * Theme.ui
        backer.sourceSize.height: actualSize * Theme.ui
        source: row.icon
        visible: row.icon !== ""
        asynchronous: true
    }

    // No themed icon: the glyph, or a monitor glyph on the fill.
    Rectangle {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: row.glyph !== "" ? 22 : 24
        height: width
        radius: row.glyph !== "" ? 0 : 7
        color: row.glyph !== "" ? "transparent" : Theme.fill
        visible: row.icon === ""

        Glyph {
            anchors.centerIn: parent
            size: row.glyph !== "" ? 20 : 15
            color: row.selected ? Theme.ink : Theme.inkDim
            text: row.glyph !== "" ? row.glyph : Theme.glyph.monitor
        }
    }

    Column {
        x: row.icon !== "" || row.glyph === "" ? 45 : 43
        width: parent.width - x - 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            height: 18.85
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: row.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            height: 16.68
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: row.detail
            font.family: Theme.font
            // 11.5 px (points at 96 dpi; pixelSize takes whole pixels).
            font.pointSize: Theme.pt(11.5)
            color: row.selected ? Theme.ink : Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        onTapped: row.picked()
        onDoubleTapped: row.shared()
    }
}
