// The "Do this for every conflict in this job" checkbox row of the conflict sheet.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// A labelled checkbox; `toggled` fires on a click, the owner flips `checked`.
Item {
    id: row

    property bool checked: false

    signal toggled

    height: 26

    Rectangle {
        id: box

        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        radius: 5
        color: row.checked ? Theme.accent : "transparent"
        border.width: row.checked ? 0 : 1.5
        border.color: Theme.inkDim

        Glyph {
            anchors.centerIn: parent
            visible: row.checked
            text: FileIcons.check
            size: 13
            color: Theme.inkOnAccent
        }
    }
    Text {
        anchors.left: box.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("files.conflictApplyAll.doThisForEveryConflict")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        renderType: Theme.textRendering
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: row.toggled()
    }
}
