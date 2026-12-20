// A Wallhaven tile's rings: the 3 px accent ring while selected, the 2 px hover ring faded in by opacity.
import QtQuick
import qs.services.state

Item {
    id: rings

    property bool selected: false
    property bool hot: false

    anchors.fill: parent

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        radius: 14
        opacity: rings.hot && !rings.selected ? 1 : 0
        visible: opacity > 0.001
        border.color: Theme.fillHover
        border.width: 2

        Behavior on opacity {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        radius: 14
        visible: rings.selected
        border.color: Theme.accent
        border.width: 3
    }
}
