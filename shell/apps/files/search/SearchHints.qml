// Find's footer: the key hints for moving, Quick Look, Show in folder and typing a path.
import QtQuick
import qs.apps.files.widgets

Row {
    height: 26
    spacing: 16

    KeyHint {
        anchors.verticalCenter: parent.verticalCenter
        keys: ["Up", "Down"] // i18n: not text
        text: qsTrId("files.searchHints.move")
    }
    KeyHint {
        anchors.verticalCenter: parent.verticalCenter
        keys: ["Space"] // i18n: not text
        text: qsTrId("files.searchHints.quickLook")
    }
    KeyHint {
        anchors.verticalCenter: parent.verticalCenter
        keys: ["Ctrl", "Enter"] // i18n: not text
        text: qsTrId("files.searchHints.showInFolder")
    }
    KeyHint {
        anchors.verticalCenter: parent.verticalCenter
        keys: ["/"]
        text: qsTrId("files.searchHints.typeAPathLikeDoc")
    }
}
