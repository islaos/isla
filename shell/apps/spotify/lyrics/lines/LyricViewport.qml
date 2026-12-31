pragma ComponentBehavior: Bound

// The lyrics pane's scrolling content: the lines column, the credit footer and the 48 px fades at both edges.
import QtQuick
import QtQuick.Effects
import qs.ui
import qs.services.state

Item {
    id: root

    property var rows: []
    property bool plain: false
    property bool wordMode: false
    property int current: -1
    property int focusLine: -1
    property real scrollValue: 0
    readonly property alias repeater: rep
    readonly property real columnY: column.y
    readonly property real contentHeight: content.height

    signal seek(int index)
    signal laidOut

    Item {
        id: viewport

        anchors.fill: parent
        clip: true
        layer.enabled: true
        // At the screen's pixels: the island scales its views (Theme.ui),
        // and a layer drawn at its own size would blur the lyrics.
        layer.textureSize: Qt.size(Math.ceil(width * Theme.ui * Screen.devicePixelRatio), Math.ceil(height * Theme.ui * Screen.devicePixelRatio))
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: fade
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Item {
            id: content

            objectName: "lyricsContent"

            width: parent.width
            y: -Math.round(root.scrollValue)
            height: column.y + column.height + 22 + footer.height + 120

            Column {
                id: column

                y: 40
                width: parent.width
                spacing: root.plain ? 0 : 6
                onPositioningComplete: root.laidOut()

                Repeater {
                    id: rep

                    model: root.rows

                    delegate: LyricRow {
                        required property var modelData
                        required property int index

                        line: modelData
                        lineIndex: index
                        plain: root.plain
                        wordMode: root.wordMode
                        current: !root.plain && index === root.current
                        focused: index === root.focusLine
                        onSeek: root.seek(index)
                    }
                }
            }

            Text {
                id: footer

                x: 30
                y: column.y + column.height + 22
                text: root.plain ? qsTrId("spotify.lyricViewport.lyricsFromLrclibNoTiming") : qsTrId("spotify.lyricViewport.lyricsFromLrclib")
                font.family: Theme.font
                // 11.5 px: pixelSize is an int, points are not (96 dpi).
                font.pointSize: Theme.pt(11.5)
                lineHeight: Math.round(14 * Theme.text)
                lineHeightMode: Text.FixedHeight
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }

    // The fades: transparent at both edges, opaque 48 px in. An alpha mask
    // (only its alpha counts), so "white" here is no drawn color.
    Item {
        id: fade

        anchors.fill: parent
        layer.enabled: true
        visible: false

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "transparent"
                }
                GradientStop {
                    position: 48 / fade.height
                    color: "white"
                }
                GradientStop {
                    position: 1 - 48 / fade.height
                    color: "white"
                }
                GradientStop {
                    position: 1
                    color: "transparent"
                }
            }
        }
    }
}
