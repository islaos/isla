pragma ComponentBehavior: Bound

// The first files Mirror would remove from Drive, with how many more there are.
import QtQuick
import qs.services.state
import qs.ui
import "../../core/drive-words.js" as Words

Rectangle {
    id: box

    // The paths shown, and the total that would be removed.
    property var shown: []
    property int removes: 0

    height: removals.implicitHeight + 16
    radius: 12
    color: Theme.fill
    visible: box.shown.length > 0

    Column {
        id: removals

        x: 14
        y: 8
        width: parent.width - 28

        Repeater {
            model: box.shown

            Text {
                required property string modelData
                readonly property int cut: modelData.lastIndexOf("/") + 1

                width: removals.width
                height: 29
                verticalAlignment: Text.AlignVCenter
                text: "<font color=\"" + Theme.inkDim + "\">" + Words.escape(modelData.slice(0, cut)) + "</font>" + Words.escape(modelData.slice(cut)) // i18n: not text
                textFormat: Text.StyledText
                elide: Text.ElideMiddle
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.ink
                renderType: Theme.textRendering
            }
        }
        MirrorLine {
            height: 26
            verticalAlignment: Text.AlignVCenter
            visible: box.removes > box.shown.length
            text: qsTrId("files.mirrorRemovals.andNMore", box.removes - box.shown.length)
        }
    }
}
