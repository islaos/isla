pragma ComponentBehavior: Bound

// A word-synced lyric line: each word wipes from dim to ink, left to right, as it is sung.
import QtQuick
import qs.services.state
import "../service/lyrics/lyrics.js" as Lyrics

// `words` is a line's [{ t, e, text, gap }], `endMs` the next line's start,
// `positionMs` the lyrics clock (position + offset). A word's fill is a hard
// edge at its sung fraction (clipped ink over the dim word), so no per-frame
// allocation. Under reduced motion the whole line is ink. Wraps at `width`
// when `wraps`, else stays on one line.
Flow {
    id: line

    property var words: []
    property real endMs: 0
    property real positionMs: 0
    property real pixelSize: 22
    property bool bold: true
    property real lineHeight: 30
    property color inkColor: Theme.ink
    property color restColor: Qt.alpha(Theme.ink, 0.42)

    TextMetrics {
        id: space

        font.family: Theme.font
        font.pixelSize: Theme.fs(line.pixelSize)
        font.weight: line.bold ? Font.Bold : Font.Normal
        text: " "
    }

    Repeater {
        model: line.words

        delegate: Item {
            id: word

            required property var modelData
            required property int index

            readonly property real fill: Theme.reducedMotion ? 1 : Lyrics.fillOf(line.words, index, line.endMs, line.positionMs)

            width: rest.implicitWidth + (modelData.gap ? space.advanceWidth : 0)
            height: line.lineHeight

            Text {
                id: rest

                anchors.verticalCenter: parent.verticalCenter
                text: word.modelData.text
                font: space.font
                color: line.restColor
                visible: word.fill < 1
                renderType: Theme.textRendering
            }

            Item {
                width: Math.round(rest.implicitWidth * word.fill)
                height: parent.height
                clip: true
                visible: word.fill > 0

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: word.modelData.text
                    font: space.font
                    color: line.inkColor
                    renderType: Theme.textRendering
                }
            }
        }
    }
}
