pragma ComponentBehavior: Bound

// Three dots standing for an instrumental break: they light by thirds of the gap and breathe while it plays.
import QtQuick
import qs.apps.spotify

// With `filling` each dot goes from `restAlpha` ink to full ink over its
// third of the break, while `live` (the current line) following the
// clock's break progress. `breathing` pulses opacity and scale (1.6 s,
// staggered 0.2 s) unless motion is reduced. Each dot is Isla.Playback's
// BreakDot (native/BreakDot.qml), lit and breathing in C++ with no
// binding per frame.
Row {
    id: dots

    property real size: 10
    property bool live: false
    property bool filling: true
    property bool breathing: false
    property real restAlpha: 0.34
    readonly property QtObject clock: Spotify.clock

    // native/BreakDot.qml imports Isla.Playback, so it is compiled by URL:
    // this file loads without the module (no dot shows then). Only a ready
    // component may be the delegate: a Repeater incubating one that failed
    // crashes Quickshell.
    readonly property Component dot: Qt.createComponent(Qt.resolvedUrl("native/BreakDot.qml"), Component.PreferSynchronous, dots)

    spacing: size

    Repeater {
        model: 3
        delegate: dots.dot.status === Component.Ready ? dots.dot : null
    }
}
