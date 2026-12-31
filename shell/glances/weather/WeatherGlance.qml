// The Weather glance: temperature and condition in the pill, glyph and temperature in a bubble, the hourly card.
import QtQuick
import qs.glances.kit
import qs.services.system

// Shown once Open-Meteo answered (Weather.ready).
GlanceDef {
    name: "weather" // i18n: not text
    label: qsTrId("glances.weatherGlance.weather")
    glyph: String.fromCodePoint(0xF0590)
    available: Weather.ready
    row: Component {
        WeatherRow {}
    }
    mini: Component {
        WeatherMini {}
    }
    card: Component {
        WeatherCard {}
    }
    sizes: ["S", "Wide", "Large"] // i18n: not text
    widget: Component {
        WeatherWidget {}
    }

    // "12 min ago", "now".
    function updatedLine() {
        const min = Math.floor((Date.now() - Weather.updatedAt) / 60000);
        if (Weather.updatedAt <= 0 || min < 1)
            return qsTrId("glances.weatherGlance.now");
        return min < 60 ? qsTrId("glances.weatherGlance.minAgo").arg(min) : qsTrId("glances.weatherGlance.hAgo").arg(Math.floor(min / 60));
    }

    function menuHead(entry) {
        return {
            glyph: Weather.glyph,
            text: Weather.place ? Weather.place + ", " : "",
            bold: Weather.temperatureLabel
        };
    }

    function actions(entry) {
        return [
            {
                label: qsTrId("glances.weatherGlance.refresh"),
                glyph: String.fromCodePoint(0xF0450),
                hint: updatedLine(),
                run: () => Weather.refresh()
            },
            {
                label: qsTrId("glances.weatherGlance.openForecast"),
                glyph: String.fromCodePoint(0xF03CC),
                run: (deck, e) => e && e.side ? deck.bubbles.openCard(e.key) : deck.open(e)
            }
        ];
    }
}
