pragma ComponentBehavior: Bound

// The VPN card's Pritunl profile list and inline PIN/OTP prompt when a profile asks for authentication.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.vpn
import qs.ui
import qs.ui.scroll
import "../words.js" as Words

Column {
    id: picker

    property var deck: null
    readonly property bool prompting: Vpn.authProfile !== ""

    function takeKeys() {
        if (prompting)
            passInput.forceActiveFocus();
    }

    function submit() {
        const value = passInput.text;
        if (!value)
            return;
        passInput.text = "";
        Vpn.submitAuth(value);
    }

    function pick(profile) {
        if (!profile)
            return;
        if (profile.id === Vpn.countryId && (Vpn.on || Vpn.state === "connecting"))
            return;
        Vpn.connect(profile.id, "");
    }

    onPromptingChanged: {
        if (prompting)
            Qt.callLater(takeKeys);
        else
            passInput.text = "";
    }

    width: parent ? parent.width : 0
    spacing: 8

    Column {
        width: parent.width
        spacing: 8
        visible: picker.prompting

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
                text: Words.glyph("key")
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
                Accessible.name: Vpn.authPrompt || "Enter PIN and OTP"

                Keys.onReturnPressed: picker.submit()
                Keys.onEnterPressed: picker.submit()
                Keys.onEscapePressed: Vpn.cancelAuth()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: passInput.text === ""
                    text: Vpn.authPrompt || "Enter PIN and OTP"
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
                text: "Connect"
                onClicked: picker.submit()
            }

            PillButton {
                width: (parent.width - 8) / 2
                size: "pill"
                accent: false
                text: "Cancel"
                onClicked: Vpn.cancelAuth()
            }
        }
    }

    Rectangle {
        id: box

        readonly property color tone: Qt.tint(Theme.sheet, Theme.fill)
        readonly property int rows: Math.max(2, Math.min(6, Vpn.profiles.length))

        width: parent.width
        height: rows * 36 + 12
        radius: 22
        color: Theme.fill

        ListView {
            id: list

            anchors.fill: parent
            anchors.margins: 6
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: Vpn.profiles
            delegate: ProfileRow {
                width: list.width
                onPicked: picker.pick(modelData)
            }

            EdgeScroll {}
        }

        Label {
            anchors.centerIn: parent
            size: 13
            color: Theme.inkDim
            text: "No Pritunl profiles"
            visible: Vpn.profiles.length === 0
        }

        EdgeFade {
            visible: list.contentY > list.originY + 1
            tone: box.tone
            atTop: true
        }
        EdgeFade {
            visible: list.contentY + list.height < list.originY + list.contentHeight - 1
            tone: box.tone
            atTop: false
        }
    }
}
