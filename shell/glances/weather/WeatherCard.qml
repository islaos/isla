pragma ComponentBehavior: Bound

// The Weather card: temperature and condition, today's range, six hours ahead, and the rain line.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.system
import qs.ui
import "../../services/i18n/fill.js" as Fill

// Mock x_weather (420 x 224, r34): head with "12 min ago" at the right,
// six hour tiles (r18 on the raised surface, 6 apart), then the rain foot.
CardBody {
    id: card

    // Re-read "N min ago" each minute while open.
    readonly property real now: Clock.now.getTime()

    function updated() {
        const min = Math.floor((card.now - Weather.updatedAt) / 60000);
        if (Weather.updatedAt <= 0 || min < 1)
            return qsTrId("glances.weatherCard.now");
        return min < 60 ? qsTrId("glances.weatherCard.minAgo").arg(min) : qsTrId("glances.weatherCard.hAgo").arg(Math.floor(min / 60));
    }

    function range() {
        if (isNaN(Weather.min) || isNaN(Weather.max))
            return Weather.place;
        const r = Fill.fill(qsTrId("glances.weatherCard.lowHigh"), [Math.round(Weather.min), Math.round(Weather.max)]);
        return Weather.place ? Fill.fill(qsTrId("glances.weatherCard.text"), [Weather.place, r]) : r;
    }

    function rainText() {
        if (Weather.rainHour < 0)
            return qsTrId("glances.weatherCard.noRainInTheNext");
        return qsTrId("glances.weatherCard.rainAtTakeAnUmbrella").arg(Weather.hourLabel(Weather.rainHour));
    }

    Section {
        shown: card.shown
        delay: 60

        CardHead {
            glyph: Weather.glyph
            title: Weather.temperatureLabel + " " + Weather.condition // i18n: not text
            sub: card.range()
            note: card.updated()
            back: card.fromPanel
            onFold: card.closeRequested()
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
                    color: Theme.raised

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
                            text: Weather.hourLabel(tile.modelData.hour)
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
