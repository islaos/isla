// A flat color laid over the whole illustration.
import QtQuick

Faded {
    id: layer

    property color tint

    anchors.fill: parent

    Rectangle {
        anchors.fill: parent
        color: layer.tint
    }
}
