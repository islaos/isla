// The motion of an overlay dialog outside the island (HANDOFF "Motion"): in, scale 0.94 to 1 and opacity 0 to 1 on springs; out, 0.96 and 0; reduced motion, opacity only over 120 ms.
import QtQuick
import qs.services.state
import qs.ui.wave

// Bind the dialog's `scale` to `scale` and its `opacity` to `opacity`, and
// keep its window mapped while `visible`. Springs: scale 0.44 / 0.74 in,
// 0.38 / 0.86 out; opacity 0.3 / 1 in, 0.38 / 0.86 out. An open after a
// full close starts again from 0.94; one mid-fade carries on from where
// the dialog is. `window` steps the springs and the fade with its own
// frames, and wakes no other window (WaveSpring, WaveTween).
QtObject {
    id: motion

    property bool shown: false
    property QtObject window: null

    readonly property real scale: Theme.reducedMotion ? 1 : grow.value
    readonly property real opacity: Theme.reducedMotion ? plain : fade.value
    readonly property bool visible: shown || opacity > 0.001
    // Shown and at rest: the springs have reached their targets and
    // stopped (not merely not started yet, as in the turn that opens).
    // Under reduced motion they snap, so at once.
    readonly property bool settled: shown && !grow.moving && !fade.moving && grow.value > 0.999 && fade.value > 0.999

    onShownChanged: {
        if (shown && fade.value < 0.001)
            grow.jump(0.94);
    }

    readonly property WaveSpring grow: WaveSpring {
        target: motion.shown ? 1 : 0.96
        response: motion.shown ? 0.44 : 0.38
        dampingFraction: motion.shown ? 0.74 : 0.86
        epsilon: 0.0005
        window: motion.window
    }

    readonly property WaveSpring fade: WaveSpring {
        target: motion.shown ? 1 : 0
        response: motion.shown ? 0.3 : 0.38
        dampingFraction: motion.shown ? 1 : 0.86
        epsilon: 0.002
        window: motion.window
    }

    // Reduced motion: a plain 120 ms fade.
    property real plain: 0

    readonly property WaveTween plainFade: WaveTween {
        target: motion
        prop: "plain"
        to: motion.shown ? 1 : 0
        duration: 120
        easing: Easing.OutCubic
        window: motion.window
    }
}
