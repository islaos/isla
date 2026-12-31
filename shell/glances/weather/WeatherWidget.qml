pragma ComponentBehavior: Bound

// The weather widget: the temperature (S), with the condition and range (Wide) or the next hours (Large).
import QtQuick
import qs.glances.parts
import qs.glances.parts.widget
import qs.services.state
import qs.services.system
import qs.ui
import "../../services/i18n/fill.js" as Fill

SizedWidget {
    id: widget

    readonly property string range: isNaN(Weather.max) ? "" : Fill.fill(qsTrId("glances.weatherWidget.hL"), [Math.round(Weather.max), Math.round(Weather.min)])

    smallForm: Component {
        TileStat {
            glyph: Weather.glyph
            value: Weather.temperatureLabel
            title: qsTrId("glances.weatherWidget.weather")
        }
    }

    wideForm: Component {
        Item {
            Row {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 28
                    text: Weather.glyph
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 26
                    bold: true
                    text: Weather.temperatureLabel
                }
            }

            WideLine {
                x: 88
                width: parent.width - x
                height: parent.height
                title: Weather.condition
                sub: widget.range
            }
        }
    }

    largeForm: Component {
        WeatherHours {
            range: widget.range
        }
    }
}
