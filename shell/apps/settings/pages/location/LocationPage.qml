pragma ComponentBehavior: Bound

// The Settings app's Location: Automatic (from the network) or Manual (a city looked up by name), and today's sunset and sunrise there; the weather and night light read the same place.
import QtQuick
import qs.apps.settings.parts
import qs.control
import qs.control.display
import qs.control.parts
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
        view.keys.group("city", mode === "manual" ? 1 : 0, 1, () => finder.edit()),
        view.keys.group("matches", mode === "manual" ? Places.results.length : 0, 1, i => page.pick(Places.results[i]))
    ]

    function pickMode(value) {
        mode = value;
        Places.reset();
        if (value === "auto" && Weather.manual)
            Weather.setAutomatic();
        else if (value === "manual")
            finder.edit();
    }

    function pick(place) {
        Weather.setManual(place.latitude, place.longitude, place.name);
        finder.clear();
        Places.reset();
        page.view.keys.forceActiveFocus();
    }

    function found() {
        if (Weather.place !== "" && !Weather.manual)
            return qsTr("Approximate, from your network: %1. The weather glance already uses the same place.").arg(Weather.place);
        return qsTr("Finding your place from the network.");
    }

    function chosen() {
        if (Weather.manual)
            return qsTr("Set to %1. Type another city to change it.").arg(Weather.place || qsTr("a place"));
        return qsTr("Type your city and press Enter.");
    }

    onShownChanged: if (!shown)
        Places.reset()

    Group {
        shown: page.shown
        delay: 80

        InfoRow {
            glyph: Theme.glyph.mapMarker
            title: qsTr("Location")
            sub: qsTr("For the weather and the sunset of night light")

            Segmented {
                id: choice

                label: qsTr("Location")
                options: [["auto", qsTr("Automatic")], ["manual", qsTr("Manual")]]
                current: page.mode
                focused: page.view.keys.indexIn("mode") === 0
                onPicked: value => page.pickMode(value)
            }
        }

        Hint {
            text: page.mode === "auto" ? page.found() : page.chosen()
        }

        CitySearch {
            id: finder

            width: parent.width
            owner: page
        }

        SunTimes {}
    }
}
