pragma ComponentBehavior: Bound

// Loading placeholders for the Agenda card's list: five quiet rows that pulse, each 120 ms after the one above.
import QtQuick
import QtQuick.Layouts
import qs.services.state
import qs.ui.wave

// Mock .c-skel: rows 40 tall, gap 6, padding 0 10, gap 10: a 38 x 12 time,
// a 4 x 22 bar, a 12 px line at 72, 54, 64, 46, 60% of the row. Fill hover,
// radius 6; opacity 1 to 0.4 and back over 1.4 s. Static under reduced motion.
Column {
    id: skeleton

    width: parent ? parent.width : 0
    spacing: 6

    Repeater {
        model: [0.72, 0.54, 0.64, 0.46, 0.60]

        delegate: Item {
            id: bar

            required property real modelData
            required property int index

            width: skeleton.width
            height: 40

            // 120 ms a row after the one above, then 1 to 0.4 and back over
            // 1.4 s, on this window's frames only (WaveLoop).
            WaveLoop {
                target: line
                prop: "opacity"
                keys: [1, 0.4, 1]
                durations: [700, 700]
                easings: [Easing.InOutQuad, Easing.InOutQuad]
                delay: bar.index * 120
                rest: 1
                running: !Theme.reducedMotion && bar.visible
            }

            RowLayout {
                id: line

                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 12
                    radius: 6
                    color: Theme.fillHover
                }
                Rectangle {
                    Layout.preferredWidth: 4
                    Layout.preferredHeight: 22
                    radius: 2
                    color: Theme.fillHover
                }
                Rectangle {
                    Layout.preferredWidth: line.width * bar.modelData
                    Layout.preferredHeight: 12
                    radius: 6
                    color: Theme.fillHover
                }
                Item {
                    Layout.fillWidth: true
                }
            }
        }
    }
}
