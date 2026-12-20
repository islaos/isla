pragma ComponentBehavior: Bound

// The Settings app's Location: Automatic (from the network) or Manual (a city looked up by name), and today's sunset and sunrise there; the weather and night light read the same place.
import QtQuick
import qs.apps.settings.parts
import qs.control
import qs.control.display
import qs.control.parts
import qs.control.states
import qs.services.location
import qs.services.state
import qs.services.system
import qs.settings

// HANDOFF "Slice 15", Location. The place is Weather's (weather.json, or
// IP geolocation when it has none), which night light's sunset schedule
// reads too. Manual shows the field until a city is picked from the
// matches; Automatic empties the file at once. Keyboard stops: the
// choice (Left and Right), the field (Enter types), each match.
ControlPage {
    id: page

    // "auto" or "manual": Manual shows the field before any city is set.
    property string mode: Weather.manual ? "manual" : "auto"

    sections: [
        view.keys.group("mode", 1, 1, () => {}, (i, dir) => {
            choice.move(dir);
            return true;
        }),
        view.keys.group("city", mode === "manual" ? 1 : 0, 1, () => city.edit()),
        view.keys.group("matches", mode === "manual" ? Places.results.length : 0, 1, i => page.pick(Places.results[i]))
    ]

    function pickMode(value) {
        mode = value;
        Places.reset();
        if (value === "auto" && Weather.manual)
            Weather.setAutomatic();
        else if (value === "manual")
            city.edit();
    }

    function pick(place) {
        Weather.setManual(place.latitude, place.longitude, place.name);
        city.text = "";
        Places.reset();
        page.view.keys.forceActiveFocus();
    }

    onShownChanged: if (!shown)
        Places.reset()

    Group {
        shown: page.shown
        delay: 80

        InfoRow {
            glyph: Theme.glyph.mapMarker
            title: "Location"
            sub: "For the weather and the sunset of night light"

            Segmented {
                id: choice

                label: "Location"
                options: [["auto", "Automatic"], ["manual", "Manual"]]
                current: page.mode
                focused: page.view.keys.indexIn("mode") === 0
                onPicked: value => page.pickMode(value)
            }
        }

        Hint {
            text: page.mode === "auto" ? (Weather.place !== "" && !Weather.manual ? "Approximate, from your network: " + Weather.place + ". The weather glance already uses the same place." : "Finding your place from the network.") : Weather.manual ? "Set to " + (Weather.place || "a place") + ". Type another city to change it." : "Type your city and press Enter."
        }

        Item {
            width: parent.width
            height: city.height + 8
            visible: page.mode === "manual"

            CityField {
                id: city

                x: 12
                width: parent.width - 24
                failed: Places.error !== ""
                focused: page.view.keys.indexIn("city") === 0
                onSubmitted: text => Places.search(text)
                onLeave: page.view.keys.forceActiveFocus()
            }
        }

        LoadingBar {
            x: 12
            width: parent.width - 24
            visible: page.mode === "manual" && Places.searching
            label: "Looking up the city"
        }

        LoadingBar {
            x: 12
            width: parent.width - 24
            visible: page.mode === "auto" && Weather.place === "" && !Weather.manual
            label: "Finding your place"
        }

        RetryLine {
            x: 12
            width: parent.width - 24
            text: page.mode === "manual" ? Places.error : ""
            onRetried: Places.search(city.text !== "" ? city.text : Weather.place)
        }

        Repeater {
            model: page.mode === "manual" ? Places.results : []

            delegate: ListRow {
                required property var modelData
                required property int index

                compact: true
                glyph: Theme.glyph.mapMarker
                glyphColor: Theme.inkDim
                title: modelData.name
                sub: modelData.region
                focused: page.view.keys.indexIn("matches") === index
                onClicked: page.pick(modelData)
            }
        }

        SunTimes {}
    }
}
