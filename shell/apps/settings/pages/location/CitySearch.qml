pragma ComponentBehavior: Bound

// Location's Manual search: the city field, what it is waiting for or what went wrong, and the places it found.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.location
import qs.services.state
import qs.services.system

Column {
    id: search

    // The Location page: its mode, keyboard stops and pick().
    required property var owner

    function edit() {
        city.edit();
    }

    function clear() {
        city.text = "";
    }

    Item {
        width: parent.width
        height: city.height + 8
        visible: search.owner.mode === "manual"

        CityField {
            id: city

            x: 12
            width: parent.width - 24
            failed: Places.error !== ""
            focused: search.owner.view.keys.indexIn("city") === 0
            onSubmitted: text => Places.search(text)
            onLeave: search.owner.view.keys.forceActiveFocus()
        }
    }

    LoadingBar {
        x: 12
        width: parent.width - 24
        visible: search.owner.mode === "manual" && Places.searching
        label: qsTrId("settings.citySearch.lookingUpTheCity")
    }

    LoadingBar {
        x: 12
        width: parent.width - 24
        visible: search.owner.mode === "auto" && Weather.place === "" && !Weather.manual
        label: qsTrId("settings.citySearch.findingYourPlace")
    }

    RetryLine {
        x: 12
        width: parent.width - 24
        text: search.owner.mode === "manual" ? Places.error : ""
        onRetried: Places.search(city.text !== "" ? city.text : Weather.place)
    }

    Repeater {
        model: search.owner.mode === "manual" ? Places.results : []

        delegate: ListRow {
            required property var modelData
            required property int index

            compact: true
            glyph: Theme.glyph.mapMarker
            glyphColor: Theme.inkDim
            title: modelData.name
            sub: modelData.region
            focused: search.owner.view.keys.indexIn("matches") === index
            onClicked: search.owner.pick(modelData)
        }
    }
}
