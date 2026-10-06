// The Clima glance: temperature and condition in the pill, glyph and temperature in a bubble, the hourly card.
import QtQuick
import qs.glances.kit
import qs.services.system

// Shown once Open-Meteo answered (Weather.ready).
GlanceDef {
    name: "weather"
    label: "Clima"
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

    // "há 12 min", "agora".
    function updatedLine() {
        const min = Math.floor((Date.now() - Weather.updatedAt) / 60000);
        if (Weather.updatedAt <= 0 || min < 1)
            return "agora";
        return min < 60 ? "h\u00e1 " + min + " min" : "h\u00e1 " + Math.floor(min / 60) + " h";
    }

    function menuHead(entry) {
        return { glyph: Weather.glyph, text: Weather.place ? Weather.place + ", " : "", bold: Weather.temperatureLabel };
    }

    function actions(entry) {
        return [
            { label: "Atualizar", glyph: String.fromCodePoint(0xF0450), hint: updatedLine(), run: () => Weather.refresh() },
            { label: "Abrir previs\u00e3o", glyph: String.fromCodePoint(0xF03CC), run: (deck, e) => e && e.side ? deck.bubbles.openCard(e.key) : deck.open(e) }
        ];
    }
}
