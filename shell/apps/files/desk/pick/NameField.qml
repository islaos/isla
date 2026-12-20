// The pick bar's "save as" field: the proposed name, blurred in demo mode, with an inline error on the right.
import QtQuick
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

Rectangle {
    id: field

    // The Desk's pick controller and its folder (for the demo reveal).
    required property var desk
    readonly property alias input: nameInput

    height: 34
    radius: 17
    visible: desk.pick.save
    color: Theme.fill
    border.width: desk.pick.error !== "" || nameInput.activeFocus ? 1 : 0
    border.color: desk.pick.error !== "" ? Theme.danger : Theme.accent

    TextInput {
        id: nameInput

        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.right: errorText.visible ? errorText.left : parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        selectByMouse: true
        renderType: Theme.textRendering
        // Demo mode: the app's proposed name, saved into this folder.
        layer.enabled: field.desk.pick.save && !Demo.reveals(field.desk.folder.path)
        layer.effect: DemoBlur {}
        onTextChanged: field.desk.pick.error = ""
        Keys.onPressed: event => {
            if (field.desk.shortcuts.nameKey(event))
                event.accepted = true;
        }
    }

    Text {
        id: errorText

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        visible: field.desk.pick.error !== ""
        text: field.desk.pick.error
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.danger
        renderType: Theme.textRendering
    }
}
