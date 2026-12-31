// The form's foot: the error line (when saving failed) over Cancel and Save (Ctrl+Enter).
import QtQuick
import qs.apps.calendar.compose.kit
import qs.services.state

Column {
    id: foot

    property string error: ""
    property bool busy: false

    signal cancel
    signal save

    spacing: 6

    Text {
        visible: foot.error !== ""
        width: parent.width
        text: foot.error
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.danger
        renderType: Theme.textRendering
    }
    Item {
        width: parent.width
        height: 38

        PillButton {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            ghost: true
            text: qsTrId("calendar.formFoot.cancel")
            onClicked: foot.cancel()
        }
        PillButton {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            accent: true
            text: qsTrId("calendar.formFoot.save")
            keyHint: "Ctrl ↵" // i18n: not text
            available: !foot.busy
            onClicked: foot.save()
        }
    }
}
