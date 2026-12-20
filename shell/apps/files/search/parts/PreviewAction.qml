// One action line of Find's preview card: glyph, label and key hint, click to run.
import QtQuick
import qs.apps.files.widgets
import qs.services.state
import qs.ui

Item {
    id: action

    required property string glyph
    required property string label
    required property var keys

    signal triggered

    height: 32

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -6
        anchors.rightMargin: -6
        radius: 8
        color: actionMouse.containsMouse ? Theme.fill : "transparent"
    }
    Glyph {
        id: actionGlyph

        anchors.verticalCenter: parent.verticalCenter
        text: action.glyph
        size: 15
        color: Theme.inkDim
    }
    Text {
        anchors.left: actionGlyph.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: action.label
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        renderType: Theme.textRendering
    }
    KeyHint {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        keys: action.keys
    }
    MouseArea {
        id: actionMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: action.triggered()
    }
}
