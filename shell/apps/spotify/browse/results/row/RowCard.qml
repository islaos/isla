// The lifted card behind a queue row while it is dragged: inset 6 px so it stays in the pane.
import QtQuick
import QtQuick.Effects
import qs.ui
import qs.services.state

Item {
    id: root

    property bool lifted: false

    anchors.fill: parent

    RectangularShadow {
        anchors.fill: liftedCard
        visible: root.lifted
        radius: 12
        blur: 24
        offset.y: 10
        color: Theme.shadow
    }
    Rectangle {
        id: liftedCard

        x: 6
        width: parent.width - 12
        height: parent.height
        visible: root.lifted
        radius: 12
        color: Theme.overlay
        border.width: 1
        border.color: Theme.line
    }
}
