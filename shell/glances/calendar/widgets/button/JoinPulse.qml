// The Join button's halo: a 6 px accent glow that swells and settles, a steady ring under reduced motion.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.wave

// Box-shadow keyframes: out to 6 px while fading from 0.55 alpha at mid
// cycle, back in by the end. The level is sin(PI * h) for h an InOutSine 0
// to 1 over 1.6 s; both halves are a spline of that curve (within 0.0008,
// 0.005 px), animating the halo's margins and opacity directly, on this
// window's frames only (WaveLoop).
Rectangle {
    id: halo

    property bool running: false
    // sin(PI * InOutSine(q / 2)) for q 0 to 1, as four cubic segments, and
    // its mirror for the way back.
    readonly property list<real> swellCurve: [0.0833, 0.0, 0.1667, 0.0412, 0.25, 0.1193, 0.3333, 0.1974, 0.4167, 0.3137, 0.5, 0.444, 0.5833, 0.5743, 0.6667, 0.7173, 0.75, 0.8247, 0.8333, 0.9321, 0.9167, 1.0, 1.0, 1.0]
    readonly property list<real> settleCurve: [0.0833, 0.0, 0.1667, 0.0679, 0.25, 0.1753, 0.3333, 0.2827, 0.4167, 0.4257, 0.5, 0.556, 0.5833, 0.6863, 0.6667, 0.8026, 0.75, 0.8807, 0.8333, 0.9588, 0.9167, 1.0, 1.0, 1.0]

    // Qt clamps a radius to half the smaller side: a pill at any size.
    radius: 1000
    color: Theme.reducedMotion ? Theme.accent : Qt.alpha(Theme.accent, 0.55)

    WaveLoop {
        target: halo
        prop: "anchors.margins"
        keys: [0, -6, 0]
        durations: [800, 800]
        easings: [halo.swellCurve, halo.settleCurve]
        rest: Theme.reducedMotion ? -2 : 0
        running: halo.running
    }
    WaveLoop {
        target: halo
        prop: "opacity"
        keys: [1, 0, 1]
        durations: [800, 800]
        easings: [halo.swellCurve, halo.settleCurve]
        rest: 1
        running: halo.running
    }
}
