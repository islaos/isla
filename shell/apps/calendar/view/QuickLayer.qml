pragma ComponentBehavior: Bound

// Quick add over the app: a dim layer and the card 132 from the top (under the day heads), springing in from 0.96 at its top centre.
import QtQuick
import qs.apps.calendar.compose
import qs.services.state
import qs.ui

Item {
    id: layer

    required property var view
    readonly property bool open: view.pane === "quick"

    anchors.fill: parent
    visible: pop.value > 0.01

    Spring {
        id: pop

        target: layer.open ? 1 : 0
        response: 0.3
        dampingFraction: 0.86
        epsilon: 0.002
        window: layer.Window.window
    }

    Rectangle {
        anchors.fill: parent
        radius: 28
        color: Theme.scrim
        opacity: Math.min(1, pop.value)

        MouseArea {
            anchors.fill: parent
            onClicked: layer.view.closePane()
        }
    }

    Loader {
        x: Math.round((layer.width - width) / 2)
        y: 132
        width: 520
        height: item ? (item as Item).implicitHeight : 0
        active: layer.open || pop.value > 0.01
        opacity: Math.min(1, pop.value)
        scale: 0.96 + 0.04 * pop.value
        transformOrigin: Item.Top
        sourceComponent: QuickAdd {
            view: layer.view
        }
    }
}
