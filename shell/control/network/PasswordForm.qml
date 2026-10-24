pragma ComponentBehavior: Bound

// The open row's password form: the field with its key glyph and show or hide button, the error under it, then Cancel and Connect.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.ui

// HANDOFF "Field" (40 high, radius 20, `input`, padding 0 4 0 16, gap 8,
// key glyph 16 dim, 14 px text, faint placeholder; focus: a 2 px accent
// ring; error: a danger ring and danger text) and "States", error (alert
// glyph and 12 px danger text, 8 apart, 8 under the field). Cancel
// (quiet) and Connect (primary) sit right, 12 under it. It takes the
// keyboard as it opens; Enter connects, Esc cancels, Tab and the arrows
// hand the keys back to the page's stops. The field is cleared on every
// submit, and its text never leaves for anywhere but NetworkManager.
Column {
    id: form

    required property var wifi
    required property var net
    // The hub keys' focused stop here: "field", "eye", "cancel", "connect" or "".
    property string focusKey

    // Tab or an arrow out of the field: the page's next (1) or last (-1) stop.
    signal leave(int dir)

    function focusField() {
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    function submit() {
        const psk = input.text;
        if (wifi.submit(net, psk))
            input.text = "";
    }

    spacing: 0
    Component.onCompleted: focusField()

    Connections {
        target: form.wifi

        function onFormAction(key) {
            if (key === "field")
                form.focusField();
            else if (key === "eye")
                form.wifi.showPassword = !form.wifi.showPassword;
            else if (key === "cancel")
                form.wifi.close();
            else if (key === "connect")
                form.submit();
        }
    }

    Rectangle {
        id: field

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
            border.color: form.wifi.error !== "" ? Theme.danger : Theme.accent
            visible: input.activeFocus || form.wifi.error !== ""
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
            echoMode: form.wifi.showPassword ? TextInput.Normal : TextInput.Password
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
            maximumLength: 64
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            color: form.wifi.error !== "" ? Theme.danger : Theme.ink
            selectionColor: Theme.accentTint2
            selectedTextColor: Theme.ink
            clip: true
            cursorDelegate: Rectangle {
                width: 2
                radius: 1
                color: Theme.accent
                visible: input.activeFocus
            }

            Accessible.name: "Password for " + form.net.name
            Accessible.passwordEdit: !form.wifi.showPassword

            Keys.onReturnPressed: form.submit()
            Keys.onEnterPressed: form.submit()
            Keys.onEscapePressed: form.wifi.close()
            Keys.onTabPressed: form.leave(1)
            Keys.onBacktabPressed: form.leave(-1)
            Keys.onUpPressed: form.leave(-1)
            Keys.onDownPressed: form.leave(1)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Password"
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
            glyph: form.wifi.showPassword ? Theme.glyph.eyeOff : Theme.glyph.eye
            label: form.wifi.showPassword ? "Hide password" : "Show password"
            focused: form.focusKey === "eye"
            onClicked: form.wifi.showPassword = !form.wifi.showPassword
        }
    }

    Item {
        width: parent.width
        height: error.visible ? error.height + 8 : 0

        ErrorLine {
            id: error

            x: 4
            y: 8
            width: parent.width - 8
            text: form.wifi.error
        }
    }

    Item {
        width: parent.width
        height: 12 + 36

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 8

            PillButton {
                text: "Cancel"
                focused: form.focusKey === "cancel"
                onClicked: form.wifi.close()
            }
            PillButton {
                text: "Connect"
                primary: true
                focused: form.focusKey === "connect"
                onClicked: form.submit()
            }
        }
    }
}
