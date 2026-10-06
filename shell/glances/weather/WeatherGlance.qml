// The Weather glance: temperature and condition in the pill, glyph and temperature in a bubble, the hourly card.
import QtQuick
import qs.glances.kit
import qs.services.system

// Shown once Open-Meteo answered (Weather.ready).
GlanceDef {
    name: "weather"
    label: "Weather"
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

    // "12 min ago", "now".
    function updatedLine() {
        const min = Math.floor((Date.now() - Weather.updatedAt) / 60000);
        if (Weather.updatedAt <= 0 || min < 1)
            return "now";
        return min < 60 ? min + " min ago" : Math.floor(min / 60) + " h ago";
    }

    function menuHead(entry) {
        return { glyph: Weather.glyph, text: Weather.place ? Weather.place + ", " : "", bold: Weather.temperatureLabel };
    }

    function actions(entry) {
        return [
            { label: "Refresh", glyph: String.fromCodePoint(0xF0450), hint: updatedLine(), run: () => Weather.refresh() },
            { label: "Open forecast", glyph: String.fromCodePoint(0xF03CC), run: (deck, e) => e && e.side ? deck.bubbles.openCard(e.key) : deck.open(e) }
        ];
    }
}
