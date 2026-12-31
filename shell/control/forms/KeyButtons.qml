// The key form's buttons: the link to get a key at the left; Remove key, Cancel and Save at the right.
import QtQuick
import qs.control.parts
import qs.services.state

Item {
    id: row

    required property var form
    property string inputText: ""

    width: parent.width
    height: 12 + 36

    PillButton {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        visible: row.form.linkText !== ""
        text: row.form.linkText
        glyph: Theme.glyph.openInNew
        focused: row.form.focusKey === "link"
        onClicked: row.form.linkPressed()
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: 8

        PillButton {
            visible: row.form.service.keyed
            text: qsTrId("control.keyButtons.removeKey")
            available: row.form.canSave
            focused: row.form.focusKey === "remove"
            onClicked: row.form.remove()
        }
        PillButton {
            text: qsTrId("control.keyButtons.cancel")
            focused: row.form.focusKey === "cancel"
            onClicked: row.form.closed()
        }
        PillButton {
            text: row.form.saving ? qsTrId("control.keyButtons.saving") : qsTrId("control.keyButtons.save")
            primary: true
            available: row.form.canSave && row.inputText.trim() !== ""
            focused: row.form.focusKey === "save"
            onClicked: row.form.save()
        }
    }
}
