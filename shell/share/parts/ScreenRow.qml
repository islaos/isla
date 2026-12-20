pragma ComponentBehavior: Bound

// The share picker's row of live monitor thumbnails, all at one scale.
import QtQuick
import qs.ui

Reveal {
    id: screens

    // The monitors (Quickshell.screens), the thumbnail scale, and the selected flat index.
    property var model: []
    property real factor: 0.11875
    property bool active: false
    property string screenName: ""
    property int selected: 0

    signal picked(int index)
    signal shared

    x: 24
    width: 712
    height: screenRow.height
    fromScale: 0.97

    Row {
        id: screenRow

        spacing: 20

        Repeater {
            model: screens.model

            ScreenTile {
                factor: screens.factor
                active: screens.active
                // A screen that went away, a moment before its tile.
                live: !!modelData && modelData.name !== screens.screenName
                selected: screens.selected === index
                anchors.bottom: parent ? parent.bottom : undefined
                onPicked: screens.picked(index)
                onShared: screens.shared()
            }
        }
    }
}
