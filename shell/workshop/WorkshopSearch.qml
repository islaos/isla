pragma ComponentBehavior: Bound

// The Workshop page's search field: the search glyph, the words, and Trending, Most popular and Most recent inside its end.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.services.workshop
import qs.settings
import qs.ui

// Wallhaven's field (HANDOFF "Field": 40 high, radius 20, `input`, the 16
// px search glyph dim, 14 px words, a faint placeholder, a 2 px accent
// ring while typing) with the Workshop's sorts at its end. Enter searches
// (never each key, so typing costs Steam nothing); Esc leaves the field.
// Keys: the field, the sort; adjust(1, dir) moves the sort. `leave(dir)`
// hands the keys back.
Rectangle {
    id: field

    property int focusIndex: -1
    readonly property int stops: 2

    signal leave(int dir)

    function focusInput() {
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    function activate(i) {
        if (i === 0)
            focusInput();
    }

    function adjust(i, dir) {
        if (i !== 1)
            return false;
        sort.move(dir);
        return true;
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

    TextInput {
        id: input

        x: 40
        width: sort.x - 8 - x
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        text: Workshop.query
        maximumLength: 200
        inputMethodHints: Qt.ImhNoPredictiveText
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        clip: true
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.accent
            visible: input.activeFocus
        }

        Accessible.role: Accessible.EditableText
        Accessible.name: qsTrId("workshop.workshopSearch.searchTheWorkshop")

        Keys.onReturnPressed: Workshop.setQuery(input.text.trim())
        Keys.onEnterPressed: Workshop.setQuery(input.text.trim())
        Keys.onEscapePressed: field.leave(0)
        Keys.onTabPressed: field.leave(1)
        Keys.onBacktabPressed: field.leave(-1)
        Keys.onDownPressed: field.leave(1)
        Keys.onUpPressed: field.leave(-1)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: qsTrId("workshop.workshopSearch.searchTheWorkshop")
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }

        Connections {
            target: Workshop

            function onQueryChanged() {
                input.text = Workshop.query;
            }
        }
    }

    Ring {
        shown: field.focusIndex === 0 && !input.activeFocus
        cornerRadius: 20
    }

    Segmented {
        id: sort

        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        label: qsTrId("workshop.workshopSearch.sort")
        focused: field.focusIndex === 1
        options: Workshop.sorts
        current: Workshop.sort
        onPicked: value => Workshop.setSort(value)
    }
}
