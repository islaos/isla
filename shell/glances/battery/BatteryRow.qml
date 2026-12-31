// The Device battery row in the pill: each device's glyph and battery.
import QtQuick
import qs.glances.kit

GlanceRow {
    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    Readings {
        id: line

        anchors.centerIn: parent
    }
}
