// The paste field of the ICS setup (mock .c-field.cx-url): link glyph, monospace address, accent ring when focused, a flash on paste.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts

Rectangle {
    id: field

    property alias text: input.text

    signal accepted
    signal edited

    function focusInput() {
        input.forceActiveFocus();
    }

    // Fills it in one go, like Ctrl+V, scrolled to the address's end.
    function setText(value) {
        input.text = value;
        input.lastLength = value.length;
        input.cursorPosition = value.length;
        if (!Theme.reducedMotion)
            flashOut.restart();
    }

    implicitHeight: 36
    radius: 18
    color: Theme.fill
    border.width: input.activeFocus ? 1.5 : 0
    border.color: Theme.accent

    // The paste flash: an accent wash that fades out.
    Rectangle {
        id: flash

        anchors.fill: parent
        radius: parent.radius
        color: Theme.accentTint
        opacity: 0

        NumberAnimation on opacity {
            id: flashOut

            running: false
            from: 1
            to: 0
            duration: 600
            easing.type: Easing.OutCubic
        }
    }

    Glyph {
        id: icon

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        text: Icons.link
        size: 17
        color: Theme.inkDim
    }

    TextInput {
        id: input

        property int lastLength: 0

        anchors.left: icon.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        font.family: "DejaVu Sans Mono" // i18n: not text
        font.pixelSize: Theme.fs(12)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        renderType: Theme.textRendering
        onAccepted: field.accepted()
        onTextEdited: {
            // A jump of many characters at once is a paste.
            if (text.length - lastLength > 8 && !Theme.reducedMotion)
                flashOut.restart();
            lastLength = text.length;
            field.edited();
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: qsTrId("calendar.urlField.pasteTheSecretAddressHere")
            font.family: Theme.font
            font.pointSize: Theme.pt(13.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        cursorShape: Qt.IBeamCursor
        onPressed: input.forceActiveFocus()
    }
}
