// The Weather bubble: the weather glyph and the temperature.
import QtQuick
import qs.glances.parts
import qs.services.system
import qs.ui

Item {
    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 6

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
    }
}
