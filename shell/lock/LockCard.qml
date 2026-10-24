// The lock card: the island grown to 460 wide with radius 40, hanging from the top edge, holding the clock, the media, the password form and the footer, or the Restart and Shut down countdown in their place.
import QtQuick
import qs.lock.countdown
import qs.lock.form
import qs.services.lock
import qs.ui

// HANDOFF "Slice 14": width 460, radius 40, padding 32 24 20, sections 16
// apart, `sheet`. It grows out of the resting pill (200 x 32, radius 16)
// with the island's growing springs (width 0.44 / 0.74, height 0.5 / 0.72,
// radius 0.42 / 0.9, PillMotion), its sections revealing after it, and
// shrinks back with the shrinking pair (0.38 / 0.86, 0.4 / 0.88) as the
// lock ends, so it lands where the island rests. The countdown takes the
// form's place on the same card; the height springs between the two.
Item {
    id: card

    required property var session
    // Set once the springs are in place: a target set before then snaps.
    property bool grown: false
    readonly property bool open: grown && !session.leaving
    readonly property bool asking: LockPower.action !== ""
    readonly property real padTop: 32
    readonly property real padBottom: 20
    readonly property real contentWidth: 412
    readonly property real fullHeight: padTop + (asking ? countdown.implicitHeight : form.implicitHeight) + padBottom

    width: shape.width
    height: shape.height
    Component.onCompleted: grown = true

    Spring {
        id: widthSpring

        target: card.open ? 460 : 200
        window: card.Window.window
        response: card.open ? 0.44 : 0.38
        dampingFraction: card.open ? 0.74 : 0.86
    }
    Spring {
        id: heightSpring

        target: card.open ? card.fullHeight : 32
        window: card.Window.window
        response: card.open ? 0.5 : 0.4
        dampingFraction: card.open ? 0.72 : 0.88
    }
    Spring {
        id: radiusSpring

        target: card.open ? 40 : 16
        window: card.Window.window
        response: 0.42
        dampingFraction: 0.9
    }

    IslaShape {
        id: shape

        bodyWidth: widthSpring.value
        bodyHeight: heightSpring.value
        radius: radiusSpring.value
        openness: 1
    }

    Item {
        x: shape.shoulder
        width: shape.bodyWidth
        height: shape.bodyHeight
        clip: true

        LockForm {
            id: form

            x: (parent.width - card.contentWidth) / 2
            y: card.padTop
            width: card.contentWidth
            shown: card.open && !card.asking
        }

        LockCountdown {
            id: countdown

            x: (parent.width - card.contentWidth) / 2
            y: card.padTop
            width: card.contentWidth
            shown: card.open && card.asking
        }
    }
}
