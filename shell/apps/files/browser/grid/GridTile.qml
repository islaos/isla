// The look of one grid tile: thumbnail ring, backup badge and the name on up to two lines with a selection pill.
import QtQuick
import qs.apps.files.cloud
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui.press

// A selected name sits on the accent tint, so a selection reads at a
// glance when the thumbnail is busy. The cell around it owns the mouse,
// the rename field and the drop.
Item {
    id: tile

    required property var desk
    required property var entry
    required property bool selected
    required property bool current
    required property bool renaming
    required property bool dropHot
    required property bool hovered
    property bool pressed: false
    // Demo mode: a trashed item counts where it came from.
    readonly property bool veiled: !Demo.reveals(entry.origin || entry.path)
    readonly property alias ring: ring
    // The thumbnail and the name: a left press in the gaps around
    // them goes to the rubber band.
    readonly property alias area: tileArea

    anchors.fill: parent
    scale: feedback.value

    Rectangle {
        id: ring

        x: 8
        y: 4
        width: parent.width - 16
        height: width * 0.78
        radius: 14
        color: tile.dropHot ? Theme.accent : (tile.hovered && !tile.selected ? Theme.hover : "transparent")
        border.width: tile.selected ? 3 : 0
        border.color: Theme.accent

        PressFeedback {
            id: feedback

            pressed: tile.pressed
            amount: 0.97
            ring: tile.current && tile.desk.contentFocused && tile.desk.keyed
        }

        FileThumb {
            anchors.fill: parent
            anchors.margins: 5
            entry: tile.entry
            radius: 10
            glyphOnly: tile.desk.folder.isDrive || tile.desk.folder.isPacked
        }

        BackupMark {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            desk: tile.desk
            badge: tile.desk.folder.backupBadge(tile.entry)
            size: 16
        }
    }

    Rectangle {
        anchors.horizontalCenter: label.horizontalCenter
        y: label.y - 1
        width: Math.min(label.contentWidth + 12, label.width)
        height: label.contentHeight + 2
        radius: 6
        visible: tile.selected && !tile.renaming
        color: Theme.accentTint
    }

    Text {
        id: label

        anchors.top: ring.bottom
        anchors.topMargin: 6
        x: 6
        width: parent.width - 12
        visible: !tile.renaming
        text: tile.desk.folder.displayName(tile.entry)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        maximumLineCount: 2
        elide: Text.ElideMiddle
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: tile.entry.hidden && !tile.selected ? Theme.inkFaint : Theme.ink
        renderType: Theme.textRendering
        layer.enabled: tile.veiled
        layer.effect: DemoBlur {}
    }

    Item {
        id: tileArea

        x: ring.x
        y: ring.y
        width: ring.width
        height: label.y + label.height - y
    }
}
