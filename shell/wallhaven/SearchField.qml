pragma ComponentBehavior: Bound

// The Wallhaven page's search field: the search glyph, the words, the filters button, and Top, Latest and Random inside its end.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.services.wallhaven
import qs.settings
import qs.ui
import qs.wallhaven.search

// HANDOFF "Field" (40 high, radius 20, `input`, padding 0 4 0 16, gap 8,
// the 16 px search glyph dim, 14 px words, a faint placeholder, a 2 px
// accent ring while typing) and the concept's `wallhaven` scene, which
// keeps the sort at the field's end. Enter searches (never each key, so
// typing costs Wallhaven nothing); Esc leaves the field (the page's back
// on a second Esc). Keys: the field, the filters button, the sort;
// adjust(2, dir) moves the sort. `leave(dir)` hands the keys back.
Rectangle {
    id: field

    property int focusIndex: -1
    property bool filtersOpen: false
    readonly property int stops: 3

    signal toggleFilters
    signal leave(int dir)

    function focusInput() {
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    function activate(i) {
        if (i === 0)
            focusInput();
        else if (i === 1)
            toggleFilters();
    }

    function adjust(i, dir) {
        if (i !== 2)
            return false;
        sort.move(dir);
        return true;
    }

    function submit() {
        Wallhaven.filters.query = input.text.trim();
        Wallhaven.search();
    }

    width: parent ? parent.width : 0
    height: 40
    radius: 20
    color: Theme.input

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 22
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: input.activeFocus
    }

    Glyph {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        color: Theme.inkDim
        text: Theme.glyph.search
    }

    SearchInput {
        id: input

        x: 40
        width: filters.x - 8 - x
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        onSubmitted: field.submit()
        onLeave: dir => field.leave(dir)
    }

    Ring {
        shown: field.focusIndex === 0 && !input.activeFocus
        cornerRadius: 20
    }

    RoundButton {
        id: filters

        anchors.right: sort.left
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.filterVariant
        label: field.filtersOpen ? qsTrId("wallhaven.searchField.hideFilters") : qsTrId("wallhaven.searchField.filters")
        focused: field.focusIndex === 1
        onClicked: field.toggleFilters()
    }

    Segmented {
        id: sort

        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        label: qsTrId("wallhaven.searchField.sort")
        focused: field.focusIndex === 2
        options: [["toplist", qsTrId("wallhaven.searchField.top")], ["date_added", qsTrId("wallhaven.searchField.latest")], ["random", qsTrId("wallhaven.searchField.random")]]
        current: Wallhaven.filters.sorting
        onPicked: value => Wallhaven.change("sorting", value)
    }
}
