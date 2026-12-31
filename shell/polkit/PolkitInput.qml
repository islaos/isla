pragma ComponentBehavior: Bound

// The polkit dialog's input pill: the key glyph, the password TextInput with PAM's prompt as its placeholder, and show or hide.
import QtQuick
import qs.control.parts
import qs.services.polkit
import qs.services.state
import qs.ui

Rectangle {
    id: root

    property bool shown: false
    property bool hasError: false
    property alias text: input.text

    signal keyPressed(var event)
    signal toggled

    function focusField() {
        input.forceActiveFocus();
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
        border.color: root.hasError ? Theme.danger : Theme.accent
        visible: input.activeFocus || root.hasError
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
        echoMode: Polkit.echo || root.shown ? TextInput.Normal : TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhHiddenText
        maximumLength: 511
        readOnly: Polkit.busy || Polkit.failed
        persistentSelection: false
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: root.hasError ? Theme.danger : Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        clip: true
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.accent
            visible: input.activeFocus && !Polkit.busy
        }

        Accessible.name: placeholder.text
        Accessible.passwordEdit: !Polkit.echo && !root.shown

        Keys.onPressed: event => root.keyPressed(event)

        Text {
            id: placeholder

            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: Polkit.placeholder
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
        visible: !Polkit.echo
        glyph: root.shown ? Theme.glyph.eyeOff : Theme.glyph.eye
        label: root.shown ? qsTrId("polkit.polkitInput.hidePassword") : qsTrId("polkit.polkitInput.showPassword")
        onClicked: root.toggled()
    }
}
