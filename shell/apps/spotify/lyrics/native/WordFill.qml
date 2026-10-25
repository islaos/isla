// One word of a WordLine: the dim word, and the ink copy Isla.Playback's LyricFill clips to its sung part in C++.
import QtQuick
import Isla.Playback
import qs.apps.spotify.lyrics
import qs.services.state

// The delegate of WordLine's Repeater, compiled by URL there; its line is
// the WordLine it is laid out in (the Repeater's parent).
Item {
    id: word

    required property var modelData
    required property int index
    readonly property WordLine line: parent as WordLine

    width: rest.implicitWidth + (modelData.gap ? line.spaceWidth : 0)
    height: line.lineHeight

    Text {
        id: rest

        anchors.verticalCenter: parent.verticalCenter
        text: word.modelData.text
        font: word.line.font
        color: word.line.restColor
        visible: !fill.sung
        renderType: Theme.textRendering
    }

    LyricFill {
        id: fill

        clock: word.line.clock as PlaybackClock
        line: word.line.lineIndex
        word: word.index
        live: word.line.live
        atMs: word.line.atMs
        still: Theme.reducedMotion
        fullWidth: rest.implicitWidth
        height: parent.height

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: word.modelData.text
            font: word.line.font
            color: word.line.inkColor
            renderType: Theme.textRendering
        }
    }
}
