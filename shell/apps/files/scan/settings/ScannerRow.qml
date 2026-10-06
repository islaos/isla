// One scanner in the scan settings' list: name and model, highlighted when chosen.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui

Rectangle {
    id: scannerRow

    // {"url", "name", "model"} from the core.
    required property var modelData
    // The chosen scanner's url.
    required property string currentUrl
    readonly property bool chosen: modelData.url === currentUrl

    signal picked(string url)

    width: parent.width
    height: 50
    radius: 14
    color: chosen ? Theme.fillHover : (rowMouse.containsMouse ? Theme.fill : "transparent")
    Accessible.role: Accessible.RadioButton
    Accessible.name: modelData.name
    Accessible.checked: chosen

    Glyph {
        id: scannerGlyph

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        text: FileIcons.scan
        size: 20
        color: scannerRow.chosen ? Theme.accent : Theme.inkDim
    }

    Column {
        anchors.left: scannerGlyph.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: scannerRow.modelData.name
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: scannerRow.modelData.model && scannerRow.modelData.model !== scannerRow.modelData.name ? scannerRow.modelData.model : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: rowMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: scannerRow.picked(scannerRow.modelData.url)
    }
}
