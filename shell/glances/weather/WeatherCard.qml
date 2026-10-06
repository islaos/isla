pragma ComponentBehavior: Bound

// The Clima card: temperature and condition, today's range, six hours ahead, and the rain line.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.system
import qs.ui

// Mock x_weather (420 x 224, r34): head with "há 12 min" at the right,
// six hour tiles (r18 on the fill, 6 apart), then the rain foot.
CardBody {
    id: card

    // Re-read "há N min" each minute while open.
    readonly property real now: Clock.now.getTime()

    function updated() {
        const min = Math.floor((card.now - Weather.updatedAt) / 60000);
        if (Weather.updatedAt <= 0 || min < 1)
            return "agora";
        return min < 60 ? "h\u00e1 " + min + " min" : "h\u00e1 " + Math.floor(min / 60) + " h";
    }

    function range() {
        if (isNaN(Weather.min) || isNaN(Weather.max))
            return Weather.place;
        const r = "m\u00edn " + Math.round(Weather.min) + "\u00b0 m\u00e1x " + Math.round(Weather.max) + "\u00b0";
        return Weather.place ? Weather.place + ", " + r : r;
    }

    function rainText() {
        if (Weather.rainHour < 0)
            return "Sem chuva nas pr\u00f3ximas horas";
        return "Chuva \u00e0s " + Weather.rainHour + "h, leve guarda-chuva";
    }

    Section {
        shown: card.shown
        delay: 60

        CardHead {
            glyph: Weather.glyph
            title: Weather.temperatureLabel + " " + Weather.conditionPt
            sub: card.range()
            note: card.updated()
        }
    }

    Section {
        shown: card.shown
        delay: 100

        Row {
            id: strip

            width: parent.width
            spacing: 6
            visible: Weather.hours.length > 0

            Repeater {
                model: Weather.hours

                Rectangle {
                    id: tile

                    required property var modelData

                    width: (strip.width - 5 * 6) / 6
                    height: 90
                    radius: 18
                    color: Theme.fill

                    Column {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 11
                        spacing: 7

                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: 15
                            verticalAlignment: Text.AlignVCenter
                            size: 12
                            color: Theme.inkDim
                            text: tile.modelData.hour + "h"
                        }
                        Glyph {
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: 24
                            size: 19
                            text: Weather.glyphFor(tile.modelData.code, tile.modelData.day)
                        }
                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: 16
                            verticalAlignment: Text.AlignVCenter
                            size: 13
                            bold: true
                            text: Math.round(tile.modelData.temp) + "\u00b0"
                        }
                    }
                }
            }
        }
    }

    Section {
        shown: card.shown
        delay: 140

        Foot {
            glyph: String.fromCodePoint(Weather.rainHour >= 0 ? 0xF054A : 0xF0599)
            text: card.rainText()
            note: Weather.rainChance > 0 ? Weather.rainChance + "%" : ""
        }
    }
}
