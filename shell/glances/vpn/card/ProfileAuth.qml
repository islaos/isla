pragma ComponentBehavior: Bound

// The VPN card's inline PIN/OTP prompt for a profile that asks for authentication, with Connect and Cancel.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.vpn
import qs.ui
import "../words.js" as Words

Column {
    id: auth

    property alias text: passInput.text

    function focusInput() {
        passInput.forceActiveFocus();
    }

    function clear() {
        passInput.text = "";
    }

    function submit() {
        const value = passInput.text;
        if (!value)
            return;
        passInput.text = "";
        Vpn.submitAuth(value);
    }

    width: parent ? parent.width : 0
    spacing: 8

    Rectangle {
        width: parent.width
        height: 40
        radius: 20
        color: Theme.fill

        Glyph {
            id: keyGlyph

            x: 14
            width: 18
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: passInput.activeFocus ? Theme.ink : Theme.inkDim
            text: Words.glyph("key") // i18n: not text
        }

        TextInput {
            id: passInput

            x: keyGlyph.x + keyGlyph.width + 10
            width: parent.width - x - 14
            height: 30
            anchors.verticalCenter: parent.verticalCenter
            verticalAlignment: TextInput.AlignVCenter
            echoMode: TextInput.Password
            font.family: Theme.font
            font.pixelSize: Theme.fs(13.5)
            color: Theme.ink
            selectionColor: Theme.accentTint2
            selectedTextColor: Theme.ink
            cursorDelegate: Rectangle {
                width: 2
                radius: 1
                color: Theme.accent
                visible: passInput.activeFocus
            }
            clip: true
            Accessible.name: Words.prompt(Vpn.authPrompt)

            Keys.onReturnPressed: auth.submit()
            Keys.onEnterPressed: auth.submit()
            Keys.onEscapePressed: Vpn.cancelAuth()

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: passInput.text === ""
                text: Words.prompt(Vpn.authPrompt)
                font: passInput.font
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                visible: !passInput.activeFocus
                onClicked: passInput.forceActiveFocus()
            }
        }
    }

    Row {
        width: parent.width
        spacing: 8

        PillButton {
            width: (parent.width - 8) / 2
            size: "pill"
            accent: true
            glyph: Words.glyph("power")
            text: qsTrId("glances.profileAuth.connect")
            onClicked: auth.submit()
        }

        PillButton {
            width: (parent.width - 8) / 2
            size: "pill"
            accent: false
            text: qsTrId("glances.profileAuth.cancel")
            onClicked: Vpn.cancelAuth()
        }
    }
}
