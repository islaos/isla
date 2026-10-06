// A compact 32 px meeting row (mock .cl-c): one line whose width follows its content, revealed when its phase comes.
import QtQuick
import QtQuick.Layouts
import qs.ui

// Padding 0 15 0 12 (lateMin and the switch row end 4 from the edge),
// gap 8, the pill 2 px wider than the content (the mock's pad), min 120.
// The line is a RowLayout, so children centre vertically; the Reveal is
// the views.js rv(row, 70, 0.94).
Reveal {
    id: compact

    property real padLeft: 12
    property real padRight: 15
    default property alias content: line.data

    delay: 70
    fromScale: 0.94
    implicitWidth: Math.max(120, padLeft + line.implicitWidth + padRight + 2)
    implicitHeight: 32

    RowLayout {
        id: line

        x: compact.padLeft + (compact.width - compact.padLeft - compact.padRight - implicitWidth) / 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
    }
}
