pragma ComponentBehavior: Bound

// The password field: key glyph, the text input and the show or hide button, ringed on focus or error.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui

// Styled as HANDOFF "Field" (see PasswordForm). The text never leaves
// for anywhere but the owner's submit.
Rectangle {
    id: field

    required property var wifi
    required property var net
    // The hub keys' focused stop here: "eye" or "".
    property string focusKey
    property alias text: input.text

    // Enter in the field; Tab or an arrow out of it: the next (1) or last (-1) stop.
    signal submitted
    signal leave(int dir)

    function focusField() {
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    height: 40
    radius: 20
    color: Theme.input

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 22
        color: "transparent"
        border.width: 2
        border.color: field.wifi.error !== "" ? Theme.danger : Theme.accent
        visible: input.activeFocus || field.wifi.error !== ""
    }

    Glyph {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        color: Theme.inkDim
        text: Theme.glyph.key
    }

    TextInput {
        id: input

        x: 40
        width: eye.x - 8 - x
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        echoMode: field.wifi.showPassword ? TextInput.Normal : TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
        maximumLength: 64
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: field.wifi.error !== "" ? Theme.danger : Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        clip: true
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.accent
            visible: input.activeFocus
        }

        Accessible.name: qsTrId("control.passwordField.passwordFor").arg(field.net.name)
        Accessible.passwordEdit: !field.wifi.showPassword

        // A refusal stays on the field until the next keystroke.
        onTextEdited: if (field.wifi.error !== "")
            field.wifi.error = ""

        Keys.onReturnPressed: field.submitted()
        Keys.onEnterPressed: field.submitted()
        Keys.onEscapePressed: field.wifi.close()
        Keys.onTabPressed: field.leave(1)
        Keys.onBacktabPressed: field.leave(-1)
        Keys.onUpPressed: field.leave(-1)
        Keys.onDownPressed: field.leave(1)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: qsTrId("control.passwordField.password")
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    RoundButton {
        id: eye

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        glyph: field.wifi.showPassword ? Theme.glyph.eyeOff : Theme.glyph.eye
        label: field.wifi.showPassword ? qsTrId("control.passwordField.hidePassword") : qsTrId("control.passwordField.showPassword")
        focused: field.focusKey === "eye"
        onClicked: field.wifi.showPassword = !field.wifi.showPassword
    }
}
