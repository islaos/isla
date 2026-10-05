// Find's footer: the key hints for moving, Quick Look, Show in folder and typing a path.
import QtQuick
import qs.apps.files.widgets

Row {
    height: 26
    spacing: 16

    KeyHint {
        anchors.verticalCenter: parent.verticalCenter
        keys: ["Up", "Down"]
        text: "Move"
    }
    KeyHint {
        anchors.verticalCenter: parent.verticalCenter
        keys: ["Space"]
        text: "Quick Look"
    }
    KeyHint {
        anchors.verticalCenter: parent.verticalCenter
        keys: ["Ctrl", "Enter"]
        text: "Show in folder"
    }
    KeyHint {
        anchors.verticalCenter: parent.verticalCenter
        keys: ["/"]
        text: "Type a path like ~/Doc"
    }
}
