// The 2 px accent ring around the Features search while it is being typed in.
import QtQuick
import qs.services.state

Rectangle {
    anchors.fill: parent
    anchors.margins: -2
    radius: 22
    color: "transparent"
    border.width: 2
    border.color: Theme.accent
}
