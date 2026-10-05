pragma Singleton

// Current weather from Open-Meteo, for a configured place or IP geolocation.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state

// Current conditions from Open-Meteo (no key), every 20 minutes.
//
// The place comes from $XDG_CONFIG_HOME/isla/weather.json,
// {"latitude": .., "longitude": .., "name": ".."}, when it exists, and
// otherwise from IP geolocation. Any failure just leaves `ready` false, and
// the views hide the weather.
Singleton {
    id: root

    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/isla/weather.json"

    property real latitude: NaN
    property real longitude: NaN
    property string place: ""

    property bool ready: false
    property real temperature: 0
    property int code: 0
    property bool day: true

    readonly property string temperatureLabel: Math.round(temperature) + "\u00b0"
    readonly property string glyph: glyphFor(code, day)
    readonly property string condition: conditionFor(code)

    // WMO weather interpretation codes, grouped the way Open-Meteo documents them.
    function glyphFor(c, isDay) {
        const g = Theme.glyph;
        if (c === 0 || c === 1)
            return isDay ? g.sunny : g.night;
        if (c === 2)
            return isDay ? g.partlyCloudy : g.nightPartlyCloudy;
        if (c === 3)
            return g.cloudy;
        if (c === 45 || c === 48)
            return g.fog;
        if (c >= 51 && c <= 57)
            return g.rainy;
        if (c === 61 || c === 63 || c === 80 || c === 81)
            return g.rainy;
        if (c === 65 || c === 82)
            return g.pouring;
        if (c === 66 || c === 67)
            return g.snowyRainy;
        if ((c >= 71 && c <= 77) || c === 85 || c === 86)
            return g.snowy;
        if (c === 95)
            return g.lightning;
        if (c === 96 || c === 99)
            return g.lightningRainy;
        return g.cloudy;
    }

    function conditionFor(c) {
        if (c === 0)
            return "Clear";
        if (c === 1)
            return "Mostly clear";
        if (c === 2)
            return "Partly cloudy";
        if (c === 3)
            return "Overcast";
        if (c === 45 || c === 48)
            return "Fog";
        if (c >= 51 && c <= 57)
            return "Drizzle";
        if ((c >= 61 && c <= 67) || (c >= 80 && c <= 82))
            return "Rain";
        if ((c >= 71 && c <= 77) || c === 85 || c === 86)
            return "Snow";
        if (c >= 95)
            return "Thunderstorm";
        return "";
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
        if (isNaN(latitude) || isNaN(longitude))
            return;
        get("https://api.open-meteo.com/v1/forecast?latitude=" + latitude.toFixed(3)
            + "&longitude=" + longitude.toFixed(3)
            + "&current=temperature_2m,weather_code,is_day&timezone=auto", data => {
            if (!data || !data.current)
                return;
            temperature = data.current.temperature_2m;
            code = data.current.weather_code;
            day = data.current.is_day === 1;
            ready = true;
        });
    }

    FileView {
        path: root.configPath
        printErrors: false
        onLoaded: {
            try {
                const c = JSON.parse(text());
                if (typeof c.latitude === "number" && typeof c.longitude === "number") {
                    root.setPlace(c.latitude, c.longitude, c.name || "");
                    return;
                }
            } catch (e) {}
            root.locate();
        }
        onLoadFailed: root.locate()
    }

    Timer {
        interval: 20 * 60 * 1000
        running: true
        repeat: true
        onTriggered: isNaN(root.latitude) ? root.locate() : root.refresh()
    }
}
