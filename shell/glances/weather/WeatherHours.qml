pragma ComponentBehavior: Bound

// The weather widget's Large form: now, where and what comes, over the next hours.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.system
import qs.ui
import "../../services/i18n/fill.js" as Fill

Item {
    id: large

    property string range

    Row {
        id: head

        x: 14
        y: 12
        spacing: 10

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 30
            text: Weather.glyph
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            size: 32
            bold: true
            text: Weather.temperatureLabel
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter

            Label {
                width: large.width - 150
                elide: Text.ElideRight
                size: 13
                bold: true
                text: Weather.place ? Fill.fill(qsTrId("glances.weatherHours.in"), [Weather.condition, Weather.place]) : Weather.condition
                textFormat: Text.PlainText
            }

            Label {
                size: 11
                color: Theme.inkDim
                text: Weather.rainLine || large.range
            }
        }
    }

    Row {
        x: 14
        y: 68

        Repeater {
            model: Weather.hours.slice(0, 6)

            delegate: Column {
                id: hour

                required property var modelData

                width: (large.width - 28) / 6
                spacing: 3

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 11
                    color: Theme.inkDim
                    text: Weather.hourLabel(hour.modelData.hour)
                }

                Glyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 16
                    text: Weather.glyphFor(hour.modelData.code, hour.modelData.day)
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 13
                    bold: true
                    text: Math.round(hour.modelData.temp) + "°"
                }
            }
        }
    }
}
