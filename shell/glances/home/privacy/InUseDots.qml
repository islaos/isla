// The resting pill's in-use dots after the clock: 6 px, 4 apart, 8 after the clock, a screen recording in danger, the microphone in attention, a camera in success, a screen share in accent, each sliding in while in use.
import QtQuick
import qs.services.privacy
import qs.services.recorder
import qs.services.state

// HANDOFF "After the roadmap: Beyond Noctalia", "In-use dots". Each dot
// is a slot like MediaSlot's: it opens to 10 px (4 of gap, the 6 px dot)
// while its kind is in use and fades in, so the pill eases wider and the
// clock glides instead of jumping; the row's own 4 px lead makes the
// first gap 8. Nothing in use is 0 wide. Static: nothing reacts to the
// pointer, so hovering the pill never moves them. Hidden with the
// Settings app's "Show in-use dots on the pill" off (state.json's
// `inUseDots`, on by default). The recording's dot is the exception: it
// shows whatever that setting says, so a recording is never on screen
// without a mark at rest (a swipe back to Home, the recorder glance on
// another island).
Row {
    id: dots

    readonly property bool shown: IslaState.saved.inUseDots && InUse.any

    leftPadding: shown || Recorder.recording ? 4 : 0
    height: 32

    Behavior on leftPadding {
        NumberAnimation {
            duration: Theme.reducedMotion ? 0 : 320
            easing.type: Easing.OutCubic
        }
    }

    component Dot: Item {
        id: slot

        property bool open: false
        property color tint: Theme.accent

        anchors.verticalCenter: parent.verticalCenter
        width: open ? 10 : 0
        height: 6
        clip: true
        opacity: open ? 1 : 0

        Behavior on width {
            NumberAnimation {
                duration: Theme.reducedMotion ? 0 : 320
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.reducedMotion ? 140 : 240
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            x: 4
            width: 6
            height: 6
            radius: 3
            color: slot.tint
        }
    }

    Dot {
        open: Recorder.recording
        tint: Theme.danger
    }

    Dot {
        open: dots.shown && InUse.mic
        tint: Theme.attention
    }

    Dot {
        open: dots.shown && InUse.camera
        tint: Theme.success
    }

    Dot {
        open: dots.shown && InUse.screen
        tint: Theme.accent
    }
}
