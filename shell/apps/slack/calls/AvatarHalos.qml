pragma ComponentBehavior: Bound

// The green halos of a ringing call: rings that swell and fade, each half a loop behind the last.
import QtQuick
import qs.services.state
import qs.ui.wave

Item {
    id: root

    // How many halos, the picture's size and how far out they start.
    property int count: 0
    property real size: 20
    property real inset: 4
    property bool running: false

    anchors.fill: parent

    Repeater {
        model: root.count

        delegate: Rectangle {
            id: halo

            required property int index
            // Each halo half a loop behind the last.
            readonly property int lead: index % 2 === 1 ? 800 : 0

            anchors.centerIn: parent
            width: root.size + 2 * (root.inset + 2)
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 2
            border.color: Theme.successFill

            WaveLoop {
                target: halo
                prop: "scale"
                keys: [1, 1.45]
                durations: [1600]
                easings: [Easing.OutCubic]
                offset: halo.lead
                rest: 1
                running: root.running
            }
            WaveLoop {
                target: halo
                prop: "opacity"
                keys: [0.75, 0]
                durations: [1600]
                easings: [Easing.OutCubic]
                offset: halo.lead
                rest: 0.75
                running: root.running
            }
        }
    }
}
