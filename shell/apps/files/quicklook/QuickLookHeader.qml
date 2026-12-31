// Quick Look's title bar: the file's glyph, name and meta, and the Open (not on a Drive file) and Close buttons.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.apps.files.widgets
import qs.services.state
import qs.ui

Item {
    id: header

    required property QuickLookController controller

    signal openClicked
    signal closeClicked

    height: 60

    FileThumb {
        id: headerGlyph

        x: 18
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 26
        entry: header.controller.current
        glyphOnly: true
        tile: false
    }

    Column {
        anchors.left: headerGlyph.right
        anchors.leftMargin: 12
        anchors.right: actions.left
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
            width: parent.width
            text: header.controller.current ? header.controller.current.name : ""
            elide: Text.ElideMiddle
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
            layer.enabled: header.controller.veiled
            layer.effect: DemoBlur {}
        }

        Text {
            width: parent.width
            text: header.controller.meta(header.controller.current)
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: actions

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        PickButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: header.controller.current !== null && !header.controller.onDrive
            accent: true
            text: header.controller.appName !== "" ? qsTrId("files.quickLookHeader.openIn").arg(header.controller.appName) : qsTrId("files.quickLookHeader.open")
            onClicked: header.openClicked()
        }

        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 34
            glyph: FileIcons.close
            label: qsTrId("files.quickLookHeader.close")
            onClicked: header.closeClicked()
        }
    }
}
