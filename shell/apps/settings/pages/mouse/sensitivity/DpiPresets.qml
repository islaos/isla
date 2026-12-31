pragma ComponentBehavior: Bound

// The DPI presets as small buttons, the one in use filled as chosen.
import QtQuick
import qs.control.parts
import qs.services.state

Row {
    id: pills

    property var presets: []
    property int current: 0
    // The one under the keys' ring, -1 for none.
    property int focusAt: -1

    signal picked(int value)

    spacing: 6

    Repeater {
        model: pills.presets

        delegate: PillButton {
            required property int index
            required property int modelData

            text: modelData
            small: true
            focused: index === pills.focusAt
            color: pills.current === modelData ? Theme.selected : Theme.fill
            onClicked: pills.picked(modelData)
        }
    }
}
