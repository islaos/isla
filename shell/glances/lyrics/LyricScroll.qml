pragma ComponentBehavior: Bound

// Five lyric lines around the current one: the current 18 bold in ink, the rest 15 faint (past ones dimmer), sliding as lines change.
import QtQuick
import qs.apps.spotify
import qs.glances.parts
import qs.services.state

// Mock .x-lyrics: padding 6 14 14, 6 between lines; lines 21 tall, the
// current one 24. Every line before the current one is 21 tall, so the
// list slides by 27 px per line (300 ms OutCubic, a jump under reduced
// motion) and the current line always sits third.
Item {
    id: scroll

    readonly property var lines: Spotify.lyrics && Spotify.lyrics.lines ? Spotify.lyrics.lines : []
    readonly property int at: Spotify.currentLine
    readonly property int step: 27

    width: parent ? parent.width : 0
    implicitHeight: 6 + 4 * 21 + 24 + 4 * 6 + 14

    Item {
        x: 14
        y: 6
        width: parent.width - 28
        height: 4 * 21 + 24 + 4 * 6
        clip: true

        Column {
            id: list

            width: parent.width
            spacing: 6
            y: (2 - scroll.at) * scroll.step

            Behavior on y {
                enabled: !Theme.reducedMotion
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }

            Repeater {
                model: scroll.lines

                Label {
                    required property var modelData
                    required property int index
                    readonly property bool now: index === scroll.at

                    width: list.width
                    height: now ? 24 : 21
                    verticalAlignment: Text.AlignVCenter
                    size: now ? 18 : 15
                    bold: now
                    elide: Text.ElideRight
                    color: now ? Theme.ink : Theme.inkFaint
                    opacity: index < scroll.at ? 0.7 : 1
                    text: modelData.text !== "" ? modelData.text : "\u266a"

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.reducedMotion ? 0 : 300
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
    }
}
