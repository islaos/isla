// An S widget that is itself a switch: the whole tile acts, under a spoken name.
import QtQuick

MouseArea {
    id: tap

    property string label

    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: tap.clicked(null)
}
