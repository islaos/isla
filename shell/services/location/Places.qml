pragma Singleton

// Finds a place by name for the Settings app's Location, Manual: Open-Meteo's geocoding (no key), up to four matches with their region and country.
import QtQuick
import Quickshell

// search(name) asks once per Enter, never while typing; a newer search
// drops the answer of an older one (`asked`). `results` are
// [{ name, region, latitude, longitude }], `error` says what went wrong
// and what to do. Nothing runs until the user searches.
Singleton {
    id: root

    property var results: []
    property bool searching: false
    property string error: ""
    property int asked: 0

    function search(name) {
        const query = name.trim();
        results = [];
        error = "";
        if (query === "")
            return;
        searching = true;
        const id = ++asked;
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || id !== root.asked)
                return;
            root.searching = false;
            root.answer(xhr.status, xhr.responseText, query);
        };
        xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=4&language=en&format=json&name=" + encodeURIComponent(query)); // i18n: not text
        xhr.send();
    }

    function answer(status, text, query) {
        let data = null;
        try {
            data = status === 200 ? JSON.parse(text) : null;
        } catch (e) {
            data = null;
        }
        if (!data) {
            error = qsTr("Could not reach the place search. Check the connection and try again.");
            return;
        }
        results = (data.results ?? []).map(r => ({
                    name: r.name,
                    region: [r.admin1, r.country].filter(s => !!s && s !== r.name).join(", "),
                    latitude: r.latitude,
                    longitude: r.longitude
                }));
        if (results.length === 0)
            error = qsTr("No place called %1. Try the nearest city.").arg(query);
    }

    function reset() {
        asked++;
        results = [];
        searching = false;
        error = "";
    }
}
