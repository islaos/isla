// A pick list's drop (ResolutionRow's): a filled box that opens on the list spring and builds its rows only while open.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: drop

    property bool open: false
    property Component content: null
    property string label

    width: parent ? parent.width : 0
    height: spring.value
    clip: true
    visible: height > 0.5

    Spring {
        id: spring

        target: drop.open ? box.height + 8 : 0
        response: 0.3
        dampingFraction: 0.82
        epsilon: 0.5
        window: drop.Window.window
    }

    Rectangle {
        id: box

        width: parent.width
        height: ((body.item as Item)?.implicitHeight ?? 0) + 8
        radius: 14
        color: Theme.fill

        Accessible.role: Accessible.List
        Accessible.name: drop.label

        Loader {
            id: body

            x: 4
            y: 4
            width: parent.width - 8
            active: drop.open || spring.value > 0.5
            sourceComponent: drop.content
        }
    }
}
