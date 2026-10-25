pragma ComponentBehavior: Bound

// Loading placeholder rows (40 px: time, bar, title), pulsing quietly while the first sync runs.
import QtQuick
import qs.services.state
import qs.ui.wave

Column {
    id: skeleton

    property int rows: 4

    spacing: 6

    Repeater {
        model: skeleton.rows

        // The pulse fades the row itself: its bars never overlap, so the
        // pixels match fading each; on this window's frames only (WaveLoop).
        Item {
            id: row

            required property int index

            width: skeleton.width
            height: 40

            Rectangle {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 38
                height: 12
                radius: 6
                color: Theme.fillHover
            }
            Rectangle {
                x: 58
                anchors.verticalCenter: parent.verticalCenter
                width: 4
                height: 22
                radius: 2
                color: Theme.fillHover
            }
            Rectangle {
                x: 72
                anchors.verticalCenter: parent.verticalCenter
                width: (row.width - 82) * [0.72, 0.54, 0.64, 0.46, 0.6][row.index % 5]
                height: 12
                radius: 6
                color: Theme.fillHover
            }

            // Each round waits its row's 120 ms steps, then 1 to 0.4 and
            // back over 1.4 s.
            WaveLoop {
                target: row
                prop: "opacity"
                keys: [1, 1, 0.4, 1]
                durations: [row.index * 120, 700, 700]
                easings: [Easing.Linear, Easing.InOutSine, Easing.InOutSine]
                rest: 1
                running: !Theme.reducedMotion && row.visible
            }
        }
    }
}
