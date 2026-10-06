// The Weather row in the pill: glyph, temperature, the condition and when rain comes.
import QtQuick
import qs.glances.kit
import qs.glances.parts
import qs.services.state
import qs.services.system
import qs.ui

// Mock .f-weather: 32 tall, padding 0 14, 8 between (about 220 wide).
GlanceRow {
    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            text: Weather.glyph
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            text: Weather.temperatureLabel
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.inkDim
            text: [Weather.condition, Weather.rainLine].filter(s => s !== "").join(", ")
        }
    }
}
