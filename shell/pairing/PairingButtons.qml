// The pairing card's buttons: Decline and Accept at equal widths, or Cancel alone when the card shows a code to type on the device.
import QtQuick
import qs.control.parts

// HANDOFF "Slice 3": quiet Decline and primary Accept (Pair beside a code), equal width, 8
// apart; a display card has a single Cancel across. Accept fades while it
// cannot accept (an entry not full yet). `focusIndex` is the keyboard's stop:
// 0 the first button, 1 Accept, -1 none. Presses before the card arms
// never reach them (PairingView's press area takes them).
Row {
    id: buttons

    property bool display: false
    property bool canAccept: true
    property string acceptText: qsTrId("pairing.pairingButtons.accept")
    property int focusIndex: -1

    signal declined
    signal accepted

    spacing: 8

    PillButton {
        width: buttons.display ? buttons.width : (buttons.width - 8) / 2
        text: buttons.display ? qsTrId("pairing.pairingButtons.cancel") : qsTrId("pairing.pairingButtons.decline")
        quiet: !buttons.display
        focused: buttons.focusIndex === 0
        onClicked: buttons.declined()
    }
    PillButton {
        width: (buttons.width - 8) / 2
        visible: !buttons.display
        text: buttons.acceptText
        primary: true
        available: buttons.canAccept
        focused: buttons.focusIndex === 1
        onClicked: buttons.accepted()
    }
}
