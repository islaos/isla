// The lock card's footer: how many notifications wait (never what they say), and Sleep, Restart and Shut down.
import QtQuick
import qs.services.lock
import qs.services.state
import qs.ui
import "../../services/lock/words.js" as Words

// The mock's lock footer (storybook session): no line above; "3
// notifications hidden" with `bellOutline` (the count only, from
// LockFacts), then the three buttons. The layout code is not here (the
// greeter has the chip; the lock shows Caps Lock under the field). Sleep
// goes at once (the screen is locked already); Restart and Shut down ask
// first, as the countdown on this card (LockPower).
Column {
    id: footer

    Item {
        width: footer.width
        height: 52

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            visible: LockFacts.hidden > 0

            Glyph {
                anchors.verticalCenter: count.verticalCenter
                size: 14
                color: Theme.inkFaint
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
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            FooterButton {
                glyph: Theme.glyph.sleep
                label: qsTrId("lock.lockFooter.sleep")
                onClicked: LockPower.suspend()
            }
            FooterButton {
                glyph: Theme.glyph.restart
                label: qsTrId("lock.lockFooter.restart")
                onClicked: LockPower.ask("reboot")
            }
            FooterButton {
                glyph: Theme.glyph.power
                label: qsTrId("lock.lockFooter.shutDown")
                onClicked: LockPower.ask("poweroff")
            }
        }
    }
}
