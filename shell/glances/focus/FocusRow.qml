// The Focus row in the pill: the target glyph (accent while blocking), "Focus" and until when, the pause left or Off.
import QtQuick
import qs.glances.kit

// 32 tall, padding 0 14, 8 between, like the VPN row. The countdowns
// use tabular figures, so the pill keeps its width while they run.
GlanceRow {
    springSize: true
    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    FocusLine {
        id: line

        anchors.centerIn: parent
        named: true
    }
}
