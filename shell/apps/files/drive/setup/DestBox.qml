// The backup's folder in Drive as crumbs, whether it is there already, and Change.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import qs.ui
import "../../core/drive-words.js" as Words

Rectangle {
    id: box

    // The folder inside the account ("Backup/desktop/Documents").
    property string dest
    // What to say of it ("Already in Pessoal"), or "".
    property string note
    property bool changeable: true

    signal change

    // "Backup / desktop / <b>Documents</b>".
    function crumbs(path) {
        const parts = path.split("/").map(Words.escape);
        const last = parts.pop();
        return parts.concat("<b>" + last + "</b>").join(" / ");
    }

    height: 40
    radius: 12
    color: Theme.fill

    Glyph {
        id: driveMark

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        text: FileIcons.gdrive
        size: 16
        color: Theme.inkDim
    }
    Text {
        anchors.left: driveMark.right
        anchors.leftMargin: 10
        anchors.right: noteText.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: box.crumbs(box.dest)
        textFormat: Text.StyledText
        elide: Text.ElideLeft
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Text {
        id: noteText

        anchors.right: changeButton.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: box.note
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
    DeskButton {
        id: changeButton

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: 32
        fontSize: 12
        text: qsTrId("files.destBox.change")
        available: box.changeable
        onClicked: box.change()
    }
}
