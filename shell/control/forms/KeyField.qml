// The key form's hidden field: a key icon, the password input with its placeholder, the show or hide button and the focus ring.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui

Rectangle {
    id: box

    required property var form
    property alias input: entry
    width: parent.width
    height: 40
    radius: 20
    color: Theme.input

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 22
        color: "transparent"
        border.width: 2
        border.color: box.form.shownError !== "" ? Theme.danger : Theme.accent
        visible: entry.activeFocus || box.form.shownError !== ""
    }

    Glyph {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        color: Theme.inkDim
        text: Theme.glyph.key
    }

    TextInput {
        id: entry

        x: 40
        width: eye.x - 8 - x
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        echoMode: box.form.showKey ? TextInput.Normal : TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
        maximumLength: 128
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: box.form.shownError !== "" ? Theme.danger : Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        clip: true

        Accessible.name: qsTrId("control.keyField.apiKey")
        Accessible.passwordEdit: !box.form.showKey

        Keys.onReturnPressed: box.form.save()
        Keys.onEnterPressed: box.form.save()
        Keys.onEscapePressed: box.form.closed()
        Keys.onTabPressed: box.form.leave(1)
        Keys.onBacktabPressed: box.form.leave(-1)
        Keys.onDownPressed: box.form.leave(1)
        Keys.onUpPressed: box.form.leave(-1)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: entry.text === ""
            text: box.form.service.keyed ? qsTrId("control.keyField.aKeyIsKeptType") : box.form.placeholder
            font: entry.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    RoundButton {
        id: eye

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        glyph: box.form.showKey ? Theme.glyph.eyeOff : Theme.glyph.eye
        label: box.form.showKey ? qsTrId("control.keyField.hideKey") : qsTrId("control.keyField.showKey")
        focused: box.form.focusKey === "eye"
        onClicked: box.form.showKey = !box.form.showKey
    }

    Ring {
        shown: box.form.focusKey === "field" && !entry.activeFocus
        cornerRadius: 20
    }
}
