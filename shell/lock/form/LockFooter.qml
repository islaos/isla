// The lock card's footer: how many notifications wait (never what they say), the keyboard layout's code, and Suspend, Restart and Shut down.
import QtQuick
import qs.services.lock
import qs.services.state
import qs.switcher
import qs.ui
import "../../services/lock/words.js" as Words

// HANDOFF "Slice 14": a 1 px `line` above, 12 top; "3 notifications
// hidden" with `bellOutline` (the count only, from LockFacts), the layout
// code as a key cap, then the three buttons. Suspend goes at once (the
// screen is locked already); Restart and Shut down ask first, as the
// countdown on this card (LockPower).
Column {
    id: footer

    spacing: 12

    Rectangle {
        width: footer.width
        height: 1
        color: Theme.line
    }

    Item {
        width: footer.width
        height: 52

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            visible: LockFacts.hidden > 0

            Glyph {
                anchors.verticalCenter: count.verticalCenter
                size: 16
                color: Theme.inkDim
                text: Theme.glyph.bellOutline
            }
            Text {
                id: count

                text: Words.hidden(LockFacts.hidden)
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.features: {
                    "tnum": 1
                }
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Keycap {
                anchors.verticalCenter: parent.verticalCenter
                visible: LockKeyboard.layoutCode !== ""
                key: LockKeyboard.layoutCode
                Accessible.name: "Keyboard layout " + LockKeyboard.layoutCode
            }
            Item {
                width: 8
                height: 1
            }
            FooterButton {
                glyph: Theme.glyph.powerSleep
                label: "Suspend"
                onClicked: LockPower.suspend()
            }
            FooterButton {
                glyph: Theme.glyph.restart
                label: "Restart"
                onClicked: LockPower.ask("reboot")
            }
            FooterButton {
                glyph: Theme.glyph.power
                label: "Shut down"
                onClicked: LockPower.ask("poweroff")
            }
        }
    }
}
