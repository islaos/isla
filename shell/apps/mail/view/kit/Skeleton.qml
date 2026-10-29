pragma ComponentBehavior: Bound

// Loading placeholder rows shaped like the thread list (sender, date, subject, snippet), pulsing quietly.
import QtQuick
import qs.services.state
import qs.ui.wave

Column {
    id: skeleton

    property int rows: 6
    property int rowHeight: 68

    spacing: 2

    Repeater {
        model: skeleton.rows

        // The pulse fades the row itself, on this window's frames only (WaveLoop).
        Item {
            id: row

            required property int index
            readonly property real share: [0.72, 0.54, 0.64, 0.46, 0.6][index % 5]

            width: skeleton.width
            height: skeleton.rowHeight

            Rectangle {
                x: 14
                y: 14
                width: 110 + 40 * row.share
                height: 11
                radius: 5.5
                color: Theme.fillHover
            }
            Rectangle {
                x: row.width - 50
                y: 14
                width: 36
                height: 10
                radius: 5
                color: Theme.fill
            }
            Rectangle {
                x: 14
                y: 33
                width: (row.width - 28) * row.share
                height: 10
                radius: 5
                color: Theme.fillHover
                visible: row.height > 50
            }
            Rectangle {
                x: 14
                y: row.height > 50 ? 50 : 33
                width: (row.width - 28) * (row.share + 0.2)
                height: 9
                radius: 4.5
                color: Theme.fill
            }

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
