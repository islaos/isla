pragma ComponentBehavior: Bound

// The pairing card's code field: the Wi-Fi password field's look for a PIN or a 6 digit passkey, digits only.
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "Field" as the Network page's password field: 40 high, radius
// 20, `input`, the `key` glyph 16 dim at 16, 14 px digits, a faint
// placeholder, a 2 px accent ring while focused. Takes digits only, at
// most `length`; Enter asks to submit, Tab and the arrows hand the keys
// back to the card's buttons, Esc declines. Until `armed`, every other key
// is swallowed (nothing types) and reported as `early`, so keys meant for
// another window never fill it. clear() empties it: the card calls it on
// every answer and as it arms, so no code stays in it.
Rectangle {
    id: field

    property int length: 6
    property string placeholder: qsTrId("pairing.codeField.code")
    property bool armed: false
    readonly property alias text: input.text

    signal submitted
    signal escaped
    signal early
    signal leave(int dir)

    function pressed(event) {
        const leaves = {
            [Qt.Key_Tab]: 1,
            [Qt.Key_Backtab]: -1,
            [Qt.Key_Up]: -1,
            [Qt.Key_Down]: 1
        };
        if (event.key === Qt.Key_Escape)
            escaped();
        else if (!armed)
            early();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            submitted();
        else if (leaves[event.key] !== undefined)
            leave(leaves[event.key]);
        else
            return;
        event.accepted = true;
    }

    function focusField() {
        input.forceActiveFocus();
    }

    function clear() {
        input.text = "";
    }

    implicitHeight: 40
    radius: 20
    color: Theme.input

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 22
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: input.activeFocus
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
        width: field.width - x - 16
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        maximumLength: field.length
        validator: RegularExpressionValidator {
            regularExpression: /[0-9]*/
        }
        inputMethodHints: Qt.ImhDigitsOnly | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        clip: true
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.accent
            visible: input.activeFocus
        }

        Accessible.name: qsTrId("pairing.codeField.pairingCode")
        Accessible.role: Accessible.EditableText

        Keys.onPressed: event => field.pressed(event)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: field.placeholder
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
