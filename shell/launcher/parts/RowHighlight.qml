// The selected row's backing: a springing fill inside its list's content.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: root

    required property int index
    required property int pitch
    required property int rowHeight

    function snap() {
        spring.snap();
    }

    y: spring.value
    z: -1
    height: rowHeight
    radius: 16
    color: Theme.fill

    Spring {
        id: spring

        target: root.index * root.pitch
        response: 0.3
        dampingFraction: 0.82
    }
}
