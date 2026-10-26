pragma ComponentBehavior: Bound

// A word-synced lyric line: each word wipes from faint to ink, left to right, as it is sung.
import QtQuick
import qs.apps.spotify
import qs.services.state

// `words` is line `lineIndex`'s [{ t, e, text, gap }] of Spotify.lyrics.
// A word's fill is a hard edge at its sung fraction (clipped ink over the
// dim word), set in C++ by Isla.Playback's LyricFill from Spotify's lyric
// clock (WordFill.qml), so no JavaScript runs per frame. `live` follows
// the clock; otherwise the words stand at `atMs` (a preview, offset
// applied). Under reduced motion the whole line is ink. Wraps at `width`
// when `wraps`, else stays on one line.
Flow {
    id: line

    property var words: []
    property int lineIndex: -1
    property bool live: true
    property real atMs: 0
    property real pixelSize: 22
    property bool bold: true
    property real lineHeight: 30
    property color inkColor: Theme.ink
    property color restColor: Theme.inkFaint
    readonly property QtObject clock: Spotify.clock
    readonly property alias font: space.font
    readonly property real spaceWidth: space.advanceWidth

    // native/WordFill.qml imports Isla.Playback, so it is compiled by URL: this file
    // loads without the module (the lyrics then say they are unavailable,
    // and no word line is ever made).
    readonly property Component wordFill: Qt.createComponent(Qt.resolvedUrl("native/WordFill.qml"), Component.PreferSynchronous, line)

    TextMetrics {
        id: space

        font.family: Theme.font
        font.pixelSize: Theme.fs(line.pixelSize)
        font.weight: line.bold ? Font.Bold : Font.Normal
        text: " "
    }

    Repeater {
        model: line.words
        // Only a ready component: a Repeater incubating one that failed crashes.
        delegate: line.wordFill.status === Component.Ready ? line.wordFill : null
    }
}
