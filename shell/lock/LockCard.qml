// The lock card: the island grown to 460 wide with radius 40, hanging from the top edge, holding the clock, the media, the password form and the footer.
import QtQuick
import qs.lock.form

// HANDOFF "Slice 14": padding 32 24 20, sections 16 apart, `sheet`. The
// card grows out of the resting pill (CardChrome), its sections revealing
// after it, and shrinks back as the lock ends. The countdown takes the
// password form's slot (LockForm); the height springs between the two.
CardChrome {
    id: card

    required property var session
    // Set once the springs are in place: a target set before then snaps.
    property bool grown: false
    readonly property real padTop: 32
    readonly property real padBottom: 20
    readonly property real contentWidth: 412

    open: grown && !session.leaving
    fullHeight: padTop + form.implicitHeight + padBottom
    Component.onCompleted: grown = true

    LockForm {
        id: form

        x: (card.bodyWidth - card.contentWidth) / 2
        y: card.padTop
        width: card.contentWidth
        shown: card.open
    }
}
