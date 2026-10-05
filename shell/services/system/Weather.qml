pragma Singleton

// Current weather from Open-Meteo, for a configured place or IP geolocation.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state
import "wmo-codes.js" as Wmo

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
