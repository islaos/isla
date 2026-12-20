// The weather module of Home expanded: the condition glyph and the temperature.
import QtQuick
import qs.services.system
import qs.ui

Row {
    spacing: 6

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        text: Weather.glyph
    }
    ModuleLabel {
        text: Weather.temperatureLabel
        bold: true
    }
}
