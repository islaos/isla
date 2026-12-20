pragma ComponentBehavior: Bound

// One group of the Settings sidebar: its 28 px label ("System", "Look"...) and its sections, 2 apart.
import QtQuick
import qs.services.guide
import qs.services.state

// The mock's Sidebar.jsx: the label 11 bold `inkFaint`, 12 in, on the foot
// of a 28 px line; items 32 high with a 2 px gap (SideItem).
Column {
    id: group

    required property var model
    property string current
    property int focusIndex: -1
    property var flat: []

    signal picked(string id)
    signal menuRequested(string id, Item item, real x, real y)

    Item {
        width: group.width
        height: 28

        Text {
            x: 12
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            text: group.model.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            font.weight: Font.Bold
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Repeater {
        model: group.model.items

        delegate: Item {
            id: cell

            required property var modelData

            width: group.width
            height: 34

            SideItem {
                id: row

                glyph: Theme.glyph[cell.modelData.glyph] ?? ""
                title: cell.modelData.title
                current: cell.modelData.id === group.current
                marked: cell.modelData.id === "features" && Guide.hasNew
                focused: group.focusIndex >= 0 && group.flat[group.focusIndex]?.id === cell.modelData.id
                onClicked: group.picked(cell.modelData.id)
                onContextRequested: (x, y) => group.menuRequested(cell.modelData.id, row, x, y)
            }
        }
    }
}
