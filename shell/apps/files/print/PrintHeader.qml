// Print sheet header: the printer badge, the title, what is being printed and a close button.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

Item {
    id: header

    // The files to print, as the controller holds them.
    required property var files

    signal closeClicked

    height: 64

    Rectangle {
        id: badge

        x: 20
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: 12
        color: Theme.fill

        Glyph {
            anchors.centerIn: parent
            text: FileIcons.printer
            size: 19
        }
    }

    Column {
        anchors.left: badge.right
        anchors.leftMargin: 12
        anchors.right: closeButton.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            text: qsTrId("files.printHeader.print")
            font.family: Theme.font
            font.pixelSize: Theme.fs(17)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideMiddle
            text: header.files.length === 1 ? header.files[0].name : qsTrId("files.printHeader.nFileS", header.files.length)
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
            layer.enabled: header.files.length === 1 && !Demo.reveals(header.files[0].path)
            layer.effect: DemoBlur {}
        }
    }

    CircleButton {
        id: closeButton

        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        diameter: 34
        glyph: FileIcons.close
        label: qsTrId("files.printHeader.close")
        onClicked: header.closeClicked()
    }
}
