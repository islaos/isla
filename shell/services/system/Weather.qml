pragma Singleton

// Current weather and the next hours from Open-Meteo, for a configured place or IP geolocation.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state
import "wmo-codes.js" as Wmo
import "forecast.js" as Forecast

// Current conditions and the hourly forecast from Open-Meteo (no key),
// every 20 minutes.
//
// The place comes from $XDG_CONFIG_HOME/isla/weather.json,
// {"latitude": .., "longitude": .., "name": ".."}, when it exists, and
// otherwise from IP geolocation. The Settings app's Location writes the
// file (setManual, or setAutomatic's empty object) and it is watched, so
// the weather and night light follow at once. Any failure just leaves
// `ready` false, and the views hide the weather.
Singleton {
    id: root

    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/isla/weather.json"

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
    readonly property string rainLine: rainHour >= 0 ? "rain at " + hourLabel(rainHour) : ""

    // An hour of today (0 to 23) as the shell's time, "17:00".
    function hourLabel(h) {
        const d = new Date();
        d.setHours(h, 0, 0, 0);
        return Qt.formatTime(d, "HH:mm");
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
        xhr.open("GET", url);
        xhr.send();
    }

    // ipwho.is first (https, no key); ipapi.co as the fallback.
    function locate() {
        get("https://ipwho.is/", data => {
            if (data && data.success !== false && typeof data.latitude === "number") {
                setPlace(data.latitude, data.longitude, data.city || "");
                return;
            }
            get("https://ipapi.co/json/", d => {
                if (d && !d.error && typeof d.latitude === "number")
                    setPlace(d.latitude, d.longitude, d.city || "");
            });
        });
    }

    function setPlace(lat, lon, name) {
        latitude = lat;
        longitude = lon;
        place = name;
        refresh();
    }

    function refresh() {
        if (fake || isNaN(latitude) || isNaN(longitude))
            return;
        get("https://api.open-meteo.com/v1/forecast?latitude=" + latitude.toFixed(3)
            + "&longitude=" + longitude.toFixed(3)
            + "&current=temperature_2m,weather_code,is_day"
            + "&hourly=temperature_2m,weather_code,precipitation_probability,is_day"
            + "&daily=temperature_2m_min,temperature_2m_max&forecast_days=2&timezone=auto", data => {
            if (fake || !data || !data.current)
                return;
            temperature = data.current.temperature_2m;
            code = data.current.weather_code;
            day = data.current.is_day === 1;
            if (data.hourly)
                applyForecast(Forecast.parse(data, 6));
            updatedAt = Date.now();
            ready = true;
        });
    }

    function applyForecast(f) {
        hours = f.hours;
        rainHour = f.rainHour;
        rainChance = f.rainChance;
        min = f.min;
        max = f.max;
    }

    // Location, Manual: this place from now on.
    function setManual(lat, lon, name) {
        writeConfig(JSON.stringify({
            latitude: lat,
            longitude: lon,
            name: name
        }, null, 2) + "\n");
    }

    // Location, Automatic: the network's place again.
    function setAutomatic() {
        writeConfig("{}\n");
    }

    // The folder may not exist yet: made first, then the file written.
    function writeConfig(text) {
        mkdir.pending = text;
        mkdir.running = true;
    }

    Process {
        id: mkdir

        property string pending

        command: ["mkdir", "-p", root.configPath.slice(0, root.configPath.lastIndexOf("/"))]
        onExited: config.setText(pending)
    }

    FileView {
        id: config

        path: root.configPath
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const c = JSON.parse(text());
                if (typeof c.latitude === "number" && typeof c.longitude === "number") {
                    root.manual = true;
                    root.setPlace(c.latitude, c.longitude, c.name || "");
                    return;
                }
            } catch (e) {}
            root.manual = false;
            root.locate();
        }
        onLoadFailed: {
            root.manual = false;
            root.locate();
        }
    }

    Timer {
        interval: 20 * 60 * 1000
        running: true
        repeat: true
        onTriggered: isNaN(root.latitude) ? root.locate() : root.refresh()
    }
}
