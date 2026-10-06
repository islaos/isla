pragma ComponentBehavior: Bound

// Loading placeholder: six row-shaped skeletons (art, title and subtitle bars, meta) with a sweeping highlight.
import QtQuick
import qs.apps.spotify.kit

// Shaped like real rows: art 40 at x 8 (round on artist pages), a 10 px
// title bar and an 8 px subtitle bar of varying widths at x 60, a 30 x 8
// meta bar at the right. Every bar is a kit Bone, so the sweep runs on all.
Column {
    id: skeleton

    property bool round: false

    Repeater {
        model: 6

        delegate: Item {
            id: bone

            required property int index

            width: skeleton.width
            height: 48

            Bone {
                x: 8
                y: 4
                width: 40
                height: 40
                radius: skeleton.round ? 20 : 8
            }
            Bone {
                x: 60
                y: 11.5
                width: 120 + (bone.index * 47) % 140
                height: 10
            }
            Bone {
                x: 60
                y: 28.5
                width: 70 + (bone.index * 31) % 80
                height: 8
            }
            Bone {
                x: parent.width - width - 10
                anchors.verticalCenter: parent.verticalCenter
                width: 30
                height: 8
            }
        }
    }
}
