// A separator in Annotate's toolbar: 1 x 24 in fillHover, 8 px clear of its neighbours.
import QtQuick
import qs.services.state

Item {
    implicitWidth: 17
    implicitHeight: 24

    Rectangle {
        anchors.centerIn: parent
        width: 1
        height: 24
        color: Theme.fillHover
    }
}
