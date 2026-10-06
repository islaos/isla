pragma ComponentBehavior: Bound

// Three dots standing for an instrumental break: they light by thirds of the gap and breathe while it plays.
import QtQuick
import qs.services.state
import "../service/lyrics/lyrics.js" as Lyrics

// `progress` is 0..1 through the break; with `filling` each dot goes from
// `restAlpha` ink to full ink over its third. `breathing` pulses opacity
// and scale (1.6 s, staggered 0.2 s) unless motion is reduced.
Row {
    id: dots

    property real size: 10
    property real progress: 0
    property bool filling: true
    property bool breathing: false
    property real restAlpha: 0.34

    // One shared phase drives all three dots.
    property real phase: 0

    spacing: size

    NumberAnimation on phase {
        from: 0
        to: 1
        duration: 1600
        loops: Animation.Infinite
        running: dots.breathing && dots.visible && !Theme.reducedMotion
    }

    Repeater {
        model: 3

        delegate: Rectangle {
            required property int index

            // 0..1..0 over the cycle, eased like CSS ease-in-out.
            readonly property real wave: 0.5 - 0.5 * Math.cos(2 * Math.PI * (dots.phase - index * 0.125 + 1))
            readonly property bool pulsing: dots.breathing && !Theme.reducedMotion

            y: (dots.height - height) / 2
            width: dots.size
            height: dots.size
            radius: dots.size / 2
            color: Qt.alpha(Theme.ink, dots.filling ? dots.restAlpha + Lyrics.dotFill(dots.progress, index) * (1 - dots.restAlpha) : dots.restAlpha)
            opacity: pulsing ? 0.35 + 0.65 * wave : 1
            scale: pulsing ? 0.85 + 0.25 * wave : 1
        }
    }
}
