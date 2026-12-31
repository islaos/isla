// The path being browsed in FolderPicker, as crumbs, with an Up button.
import QtQuick
import qs.services.state
import qs.apps.files
import qs.apps.files.widgets
import qs.ui

Item {
    id: bar

    property string remote: ""
    property string dir: ""

    // Up was clicked.
    signal up

    height: 30

    IconButton {
        id: upButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 28
        glyph: FileIcons.up
        label: qsTrId("files.folderPath.up")
        available: bar.dir !== ""
        onClicked: bar.up()
    }
    Text {
        anchors.left: upButton.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: [Files.drive.labelOf(bar.remote)].concat(bar.dir ? bar.dir.split("/") : []).join(" / ")
        elide: Text.ElideLeft
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Medium
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
