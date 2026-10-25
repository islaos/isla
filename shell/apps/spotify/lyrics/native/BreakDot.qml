// One dot of BreakDots: Isla.Playback's BreakDot sets its opacity (lit times breath) and scale in C++ over a dot of opaque ink.
import QtQuick
import Isla.Playback
import qs.apps.spotify.lyrics
import qs.services.state

// The delegate of BreakDots' Repeater, compiled by URL there; its row is
// the BreakDots it is laid out in (the Repeater's parent).
BreakDot {
    id: breakDot

    required property int index
    readonly property BreakDots row: parent as BreakDots

    clock: row.clock as PlaybackClock
    dot: index
    live: row.live
    filling: row.filling
    rest: row.restAlpha
    breathing: row.breathing
    still: Theme.reducedMotion
    y: (row.height - height) / 2
    width: row.size
    height: row.size

    Rectangle {
        anchors.fill: parent
        radius: breakDot.row.size / 2
        color: Qt.alpha(Theme.ink, 1)
    }
}
