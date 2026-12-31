// Current weather and the next hours from Open-Meteo: the state the views read, its labels and the request helper.

import QtQuick
import Quickshell
import qs.services.state
import "../wmo-codes.js" as Wmo

// The first link of Weather's chain: the properties, the condition labels
// and the XMLHttpRequest helper (Weather has the place and the refresh).
Singleton {
    id: root

    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/isla/weather.json" // i18n: not text

    property real latitude: NaN
    property real longitude: NaN
    property string place: ""
    // The place comes from weather.json (Manual), not from the network.
    property bool manual: false

    property bool ready: false
    property real temperature: 0
    property int code: 0
    property bool day: true
    // The next six hours: [{ hour, code, day, temp, chance }].
    property var hours: []
    // The first hour with rain in the next 12 (-1: none), the highest
    // chance of rain over them (%), today's range.
    property int rainHour: -1
    property int rainChance: 0
    property real min: NaN
    property real max: NaN
    // When the last answer arrived (ms since the epoch).
    property real updatedAt: 0
    // Dev hooks set the data themselves; refresh() leaves it alone then.
    property bool fake: false

    readonly property string temperatureLabel: Math.round(temperature) + "\u00b0"
    readonly property string glyph: glyphFor(code, day)
    readonly property string condition: conditionFor(code)
    // For the Weather glance: "rain at 17:00".
    readonly property string rainLine: rainHour >= 0 ? qsTrId("system.weatherState.rainAt").arg(hourLabel(rainHour)) : ""

    // An hour of today (0 to 23) as the shell's time, "17:00".
    function hourLabel(h) {
        const d = new Date();
        d.setHours(h, 0, 0, 0);
        return Qt.formatTime(d, "HH:mm"); // i18n: not text
    }

    // WMO weather interpretation codes, grouped the way Open-Meteo documents them.
    function glyphFor(c, isDay) {
        return Theme.glyph[Wmo.glyphKey(c, isDay)];
    }

    function conditionFor(c) {
        return Wmo.condition(c);
    }

    function get(url, done) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let data = null;
            if (xhr.status === 200) {
                try {
                    data = JSON.parse(xhr.responseText);
                } catch (e) {
                    data = null;
                }
            }
            done(data);
        };
        xhr.open("GET", url); // i18n: not text
        xhr.send();
    }

    function applyForecast(f) {
        hours = f.hours;
        rainHour = f.rainHour;
        rainChance = f.rainChance;
        min = f.min;
        max = f.max;
    }
}
