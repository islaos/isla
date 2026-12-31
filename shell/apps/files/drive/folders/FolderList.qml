pragma ComponentBehavior: Bound

// The folders of the Drive directory being browsed, or why there are none.
import QtQuick
import qs.services.state
import qs.apps.files
import qs.apps.files.widgets
import qs.ui

Rectangle {
    id: box

    // Folder names inside the directory.
    property var folders: []
    property bool loading: false
    property string error: ""

    // A folder row was clicked.
    signal entered(string name)

    height: 216
    radius: 12
    color: Theme.fill
    clip: true

    ListView {
        anchors.fill: parent
        anchors.margins: 4
        model: box.folders
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            id: row

            required property string modelData

            width: ListView.view.width
            height: 34
            radius: 8
            color: hover.containsMouse ? Theme.fillHover : "transparent"

            Glyph {
                id: folderMark

                x: 10
                anchors.verticalCenter: parent.verticalCenter
                text: FileIcons.kinds.folder
                size: 16
                color: FileIcons.tints.folder
            }
            Text {
                anchors.left: folderMark.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.ink
                renderType: Theme.textRendering
            }
            MouseArea {
                id: hover

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: box.entered(row.modelData)
            }
        }
    }

    Text {
        anchors.centerIn: parent
        width: parent.width - 40
        horizontalAlignment: Text.AlignHCenter
        visible: box.folders.length === 0
        text: box.loading ? qsTrId("files.folderList.loading") : (box.error || qsTrId("files.folderList.noFoldersHere"))
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: box.error ? Theme.danger : Theme.inkFaint
        renderType: Theme.textRendering
    }
}
