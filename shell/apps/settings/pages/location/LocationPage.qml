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

    sections: [view.keys.group("mode", 1, 1, () => {}, (i, dir) => {
            choice.move(dir);
            return true;
        }), view.keys.group("city", mode === "manual" ? 1 : 0, 1, () => finder.edit()), view.keys.group("matches", mode === "manual" ? Places.results.length : 0, 1, i => page.pick(Places.results[i]))]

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
            return qsTrId("settings.locationPage.approximateFromYourNetworkThe").arg(Weather.place);
        return qsTrId("settings.locationPage.findingYourPlaceFromThe");
    }

    function chosen() {
        if (Weather.manual)
            return qsTrId("settings.locationPage.setToTypeAnotherCity").arg(Weather.place || qsTrId("settings.locationPage.aPlace"));
        return qsTrId("settings.locationPage.typeYourCityAndPress");
    }

    onShownChanged: if (!shown)
        Places.reset()

    Group {
        shown: page.shown
        delay: 80

        InfoRow {
            glyph: Theme.glyph.mapMarker
            title: qsTrId("settings.locationPage.location")
            sub: qsTrId("settings.locationPage.forTheWeatherAndThe")

            Segmented {
                id: choice

                label: qsTrId("settings.locationPage.location")
                options: [["auto", qsTrId("settings.locationPage.automatic")], ["manual", qsTrId("settings.locationPage.manual")]]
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
