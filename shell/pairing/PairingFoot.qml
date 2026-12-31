// The pairing card's foot: how long it waits in words, a 2 px line that drains over those 30 s, and a note on how to reach the keyboard.
import QtQuick
import qs.services.state

// The concept's foot: 12 px faint text over a 2 px `fill` track whose faint
// bar drains left to right (a transform, linear: it is a clock, so it runs
// under reduced motion too). `restart()` begins the 30 s again.
Column {
    id: foot

    property string timeout: qsTrId("pairing.pairingFoot.declinesByItselfInS")
    property bool keyboard: true
    property real remaining

    function restart() {
        drain.restart();
    }

    spacing: 6

    Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: foot.timeout.arg(Math.max(0, Math.ceil(foot.remaining * 30)))
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    Rectangle {
        width: parent.width
        height: 2
        radius: 1
        color: Theme.fill
        clip: true

        Rectangle {
            width: parent.width
            height: parent.height
            color: Theme.inkFaint
            transform: Scale {
                xScale: foot.remaining
            }
        }
    }

    Text {
        width: parent.width
        visible: !foot.keyboard
        horizontalAlignment: Text.AlignHCenter
        text: qsTrId("pairing.pairingFoot.clickTheCardToAnswer")
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    NumberAnimation on remaining {
        id: drain

        from: 1
        to: 0
        duration: 30000
    }
}
