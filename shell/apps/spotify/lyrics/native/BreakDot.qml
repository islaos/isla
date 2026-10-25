// One dot of BreakDots: Isla.Playback's BreakDot sets its opacity (lit times breath) and scale in C++ over a dot of opaque ink.
import QtQuick
import Isla.Playback
import qs.apps.spotify.lyrics
import qs.services.state

// The delegate of BreakDots' Repeater, compiled by URL there; its row is
// the BreakDots it is laid out in (the Repeater's parent). The Repeater
// creates it before giving it that parent, and takes the parent away
// first when it removes it, so the row is read only through `?.`.
BreakDot {
    required property int index
    readonly property BreakDots row: parent as BreakDots

    clock: row?.clock as PlaybackClock
    dot: index
    live: row?.live ?? false
    filling: row?.filling ?? true
    rest: row?.restAlpha ?? 0
    breathing: row?.breathing ?? false
    still: Theme.reducedMotion
    y: ((row?.height ?? 0) - height) / 2
    width: row?.size ?? 0
    height: row?.size ?? 0

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Qt.alpha(Theme.ink, 1)
    }
}
