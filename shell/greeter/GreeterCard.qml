// The greeter card: the lock card's island with the clock, who signs in, the password form and the power footer.
import QtQuick
import qs.lock
import qs.services.greeter

// The lock card's geometry and motion (CardChrome), and the countdown in the
// form's slot (LockPower asks logind, which the `greeter` user may call on
// the active seat). The sections reveal after the card, 40 ms apart.
CardChrome {
    id: card

    property bool grown: false
    readonly property real contentWidth: 412

    signal powerRequested(Item button)

    floating: true
    open: grown && !GreeterAuth.leaving
    fullHeight: 32 + form.implicitHeight + 20
    Component.onCompleted: grown = true

    GreeterForm {
        id: form

        x: (card.bodyWidth - card.contentWidth) / 2
        y: 32
        width: card.contentWidth
        shown: card.open
        onPowerRequested: button => card.powerRequested(button)
    }
}
