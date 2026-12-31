// The hover panel's clock and weather, over a caption line (date or the hovered status).
import QtQuick
import qs.services.i18n
import qs.services.state
import qs.services.system
import qs.ui
import "../services/i18n/fill.js" as Fill

// The time grows where the compact clock sat in spirit, with the weather
// beside it. The line under it shows the date, or names whatever the pointer
// rests on: a status button (`statusHovered`, `statusCaption`) or the weather.
Column {
    id: header

    property bool statusHovered: false
    property string statusCaption

    spacing: 1

    Row {
        spacing: 12

        Text {
            id: time

            text: Clock.time
            font.family: Theme.font
            font.pixelSize: Theme.fs(30)
            font.weight: Font.Bold
            font.letterSpacing: -0.5
            color: Theme.ink
            renderType: Theme.textRendering
        }

        Row {
            // A Row's own baseline is its top; lend it the
            // temperature's so it sits on the clock's baseline.
            baselineOffset: temperature.y + temperature.baselineOffset
            anchors.baseline: time.baseline
            visible: Weather.ready
            spacing: 5

            Glyph {
                anchors.baseline: temperature.baseline
                size: 17
                color: Theme.inkDim
                text: Weather.glyph
            }
            Text {
                id: temperature

                text: Weather.temperatureLabel
                font.family: Theme.font
                font.pixelSize: Theme.fs(17)
                font.features: {
                    "tnum": 1
                }
                color: Theme.inkDim
                renderType: Theme.textRendering
            }

            HoverHandler {
                id: weatherHover
            }
        }
    }

    // Doubles as the caption for whichever status button is hovered.
    Text {
        width: 220
        elide: Text.ElideRight
        text: header.statusHovered ? header.statusCaption : weatherHover.hovered && Weather.ready ? (Weather.place ? Fill.fill(qsTrId("panel.panelHeader.in"), [Weather.condition, Weather.place]) : Weather.condition) :
        //: A date format: weekday, month, day.
        I18n.locale.toString(Clock.now, qsTrId("panel.panelHeader.ddddMmmmD"))
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
