// A rounded one-line calendar field (the mock's c-field): glyph, text input, placeholder, accent ring while focused.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: field

    property string glyph
    property string placeholder
    property alias text: input.text
    property alias input: input
    property bool italic: false

    // Every key pressed in the input; set event.accepted to consume it.
    signal keyPressed(KeyEvent event)
    signal edited

    implicitWidth: 200
    implicitHeight: 36
    radius: height / 2
    color: Theme.fill
    border.width: input.activeFocus ? 1.5 : 0
    border.color: Theme.accent

    Glyph {
        id: icon

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        visible: field.glyph !== ""
        text: field.glyph
        size: 17
        color: Theme.inkDim
    }

    TextInput {
        id: input

        anchors.left: icon.visible ? icon.right : parent.left
        anchors.leftMargin: icon.visible ? 10 : 14
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        font.family: Theme.font
        font.pointSize: Theme.pt(13.5)
        font.italic: field.italic
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        renderType: Theme.textRendering
        onTextEdited: field.edited()
        Keys.onPressed: event => field.keyPressed(event)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: field.placeholder
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onPressed: mouse => {
            input.forceActiveFocus();
            mouse.accepted = false;
        }
    }
}
