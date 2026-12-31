pragma ComponentBehavior: Bound

// A results grid's first page on its way: eight raised boxes with the loading bar.
import QtQuick
import qs.control.states
import qs.services.state

Grid {
    id: skeleton

    property real tileWidth: 0
    property real tileHeight: 0

    columns: 4
    spacing: 8

    Repeater {
        model: skeleton.visible ? 8 : 0

        delegate: Rectangle {
            width: skeleton.tileWidth
            height: skeleton.tileHeight
            radius: 14
            color: Theme.raised

            LoadingBar {
                x: 12
                width: parent.width - 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                label: qsTrId("control.gridSkeleton.searching")
            }
        }
    }
}
