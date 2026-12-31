// The live welcome's card: the islaOS mark, a short welcome and the two choices, Try islaOS and Install islaOS, with the keyboard on them.
import QtQuick
import QtQuick.Effects
import qs.control.parts
import qs.services.state
import qs.ui

Rectangle {
    id: card

    // The welcome is up on this monitor.
    property bool up: false

    // 0 is Try islaOS, 1 is Install islaOS.
    property int choice: 1

    width: 440
    height: column.implicitHeight + 48
    radius: 34
    color: Theme.sheet
    border.width: 1
    border.color: Theme.line
    focus: up

    Accessible.role: Accessible.Dialog
    Accessible.name: qsTr("Welcome to islaOS")

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            Live.tryIt();
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (card.choice === 1)
                Live.install();
            else
                Live.tryIt();
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            card.choice = 1 - card.choice;
        } else {
            return;
        }
        event.accepted = true;
    }

    RectangularShadow {
        anchors.fill: parent
        z: -1
        radius: card.radius
        blur: 80
        offset.y: 24
        color: Theme.shadow
    }

    Column {
        id: column

        x: 24
        y: 24
        width: card.width - 48
        spacing: 16

        Rectangle {
            width: 56
            height: 56
            radius: 18
            color: Theme.accentTint

            Glyph {
                anchors.centerIn: parent
                size: 28
                color: Theme.accent
                text: Theme.glyph.harddisk
            }
        }

        Column {
            width: parent.width
            spacing: 8

            Text {
                width: parent.width
                text: qsTr("Welcome to islaOS")
                font.family: Theme.font
                font.pixelSize: Theme.fs(20)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                width: parent.width
                text: qsTr("Install it on this computer, or try it first. Nothing is written to your disks until you start the installer and confirm.")
                wrapMode: Text.Wrap
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
            Text {
                width: parent.width
                text: qsTr("After Try islaOS, Install islaOS stays at the bottom right of the screen.")
                wrapMode: Text.Wrap
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }

        Row {
            anchors.right: parent.right
            spacing: 8

            PillButton {
                text: qsTr("Try islaOS")
                focused: card.up && card.choice === 0
                onClicked: Live.tryIt()
            }
            PillButton {
                text: qsTr("Install islaOS")
                glyph: Theme.glyph.harddisk
                primary: true
                focused: card.up && card.choice === 1
                onClicked: Live.install()
            }
        }
    }
}
