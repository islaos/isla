pragma ComponentBehavior: Bound

// The share picker's open windows: two columns of rows that scroll, with the selected one kept in view.
import QtQuick
import qs.ui
import qs.ui.scroll

Reveal {
    id: windows

    // Each {icon, title, app}, how many monitors come before them in the flat selection, and the selected flat index.
    property var model: []
    property int offset: 0
    property int selected: 0
    readonly property int rows: Math.ceil(model.length / 2)

    signal picked(int index)
    signal shared

    // Scrolls so window `w` (0 based) is in view.
    function reveal(w) {
        const top = Math.floor(w / 2) * 46;
        if (top < grid.contentY)
            grid.contentY = top;
        else if (top + 44 > grid.contentY + grid.height)
            grid.contentY = top + 44 - grid.height;
    }

    function rewind() {
        grid.contentY = 0;
    }

    x: 20
    width: 720
    fromScale: 0.97

    Flickable {
        id: grid

        anchors.fill: parent
        contentHeight: windows.rows * 46 - 2
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Behavior on contentY {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        Repeater {
            model: windows.model

            WindowRow {
                required property var modelData
                required property int index

                x: (index % 2) * 363
                y: Math.floor(index / 2) * 46
                width: 357
                icon: modelData.icon
                title: modelData.title
                detail: modelData.app
                selected: windows.selected === windows.offset + index
                onPicked: windows.picked(windows.offset + index)
                onShared: windows.shared()
            }
        }

        EdgeScroll {}
    }
}
