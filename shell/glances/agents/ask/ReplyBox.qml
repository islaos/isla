// A prompt's free-text answer: a 40 px pill field with its placeholder and the send button, Enter sends.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.ui

// Radius 20, ringed by the line (the accent while focused), padding 0 6
// 0 16; the 30 px send disc fills with the accent (`on`) once `ready` (text, or
// something picked, `canSend`). Enter sends; Esc goes on to the card
// (which closes).
Rectangle {
    id: box

    property string placeholder
    // False: no typing (the question takes no typed answer); the pill only
    // shows the placeholder and sends the picks.
    property bool typing: true
    property bool canSend: false
    property bool busy: false
    readonly property string text: input.text
    readonly property bool ready: !busy && ((typing && input.text.trim() !== "") || canSend)

    signal submitted(string text)

    function clear() {
        input.text = "";
    }

    function send() {
        if (ready)
            submitted(input.text.trim());
    }

    implicitHeight: 40
    radius: 20
    color: "transparent"
    border.width: 1
    border.color: input.activeFocus ? Theme.accent : Theme.line

    TextInput {
        id: input

        x: 16
        width: send.x - x - 8
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        enabled: !box.busy && box.typing
        readOnly: !box.typing
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: Theme.ink
        selectionColor: Theme.accentTint2
        renderType: Theme.textRendering
        Keys.onReturnPressed: box.send()
        Keys.onEnterPressed: box.send()

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === "" && !input.activeFocus
            size: 14
            color: Theme.inkFaint
            text: box.placeholder
        }
    }

    CircleButton {
        id: send

        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        diameter: 30
        glyphSize: 15
        on: box.ready
        dim: !box.ready
        label: "Send reply"
        glyph: Theme.glyph.send
        onClicked: box.ready ? box.send() : input.forceActiveFocus()
    }
}
