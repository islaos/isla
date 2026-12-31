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
        field.focusField();
    }

    function submit() {
        const psk = field.text;
        if (wifi.submit(net, psk))
            field.text = "";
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

    PasswordField {
        id: field

        width: parent.width
        wifi: form.wifi
        net: form.net
        focusKey: form.focusKey
        onSubmitted: form.submit()
        onLeave: dir => form.leave(dir)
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
                text: qsTrId("control.passwordForm.cancel")
                focused: form.focusKey === "cancel"
                onClicked: form.wifi.close()
            }
            PillButton {
                text: qsTrId("control.passwordForm.connect")
                primary: true
                focused: form.focusKey === "connect"
                onClicked: form.submit()
            }
        }
    }
}
