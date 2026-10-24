pragma ComponentBehavior: Bound

// The Disks tile's body: a usage bar and its caption ("/ 412 of 931 GB") for each of the first two real mounts.
import QtQuick
import qs.services.state
import "../format.js" as Format

// The concept's .dbar: bars 6 tall, radius 3, 4 below what precedes them,
// the fill track with the used share in ink; each caption 11 dim on a 16
// px line, 8 under its bar and 8 above the next bar, so bars sit 42
// apart. Two rows always (the second empty with one mount), so the tile
// keeps its height from the first sample on.
Column {
    id: bars

    property var disks: []

    spacing: 8

    Repeater {
        model: 2

        delegate: Column {
            id: disk

            required property int index
            readonly property var mount: bars.disks[index] ?? null

            width: bars.width
            spacing: 8

            Item {
                width: parent.width
                height: 10

                Rectangle {
                    y: 4
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Theme.fill
                    visible: disk.mount !== null

                    Rectangle {
                        width: disk.mount && disk.mount.total > 0 ? Math.round(parent.width * disk.mount.used / disk.mount.total) : 0
                        height: parent.height
                        radius: 3
                        color: Theme.ink
                    }
                }
            }
            Text {
                width: parent.width
                height: Theme.fs(16)
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: disk.mount ? Format.diskCaption(disk.mount) : ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
