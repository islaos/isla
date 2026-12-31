// A System card tile's frame: the head (glyph, name and live value), a body for its graph or bars, and the dim caption under it.
import QtQuick
import qs.control.states
import qs.glances.system.parts
import qs.services.state
import qs.ui

// HANDOFF slice 6: padding 14 16 16, 8 between; glyph 16 dim, name 13,
// value 15 bold on the right in its fixed box (an 18 px head, the
// concept's). `compact` (three tiles in a row, no GPU) puts the value
// under the name, the tile being too narrow for both. The body is 40
// tall (a graph) unless `bodyHeight` says otherwise (the disks' bars,
// which carry their own captions: `captioned` false). While `loading`,
// the body shows the loading bar and the value and caption stay empty.
Block {
    id: tile

    property string glyph
    property string name
    property string value
    property real valueChars: 4.2
    property string caption
    property bool captioned: true
    property real bodyHeight: 40
    property bool compact: false
    property bool loading: false
    default property alias body: area.data

    Item {
        width: parent.width
        height: column.implicitHeight

        Column {
            id: column

            width: parent.width
            spacing: 8

            Item {
                width: parent.width
                height: tile.compact ? 44 : 18

                Glyph {
                    y: 2
                    size: 16
                    color: Theme.inkDim
                    text: tile.glyph
                }
                Text {
                    x: 24
                    width: (tile.compact ? parent.width : value.x - 8) - x
                    anchors.verticalCenter: tile.compact ? undefined : parent.verticalCenter
                    y: tile.compact ? 1 : 0
                    elide: Text.ElideRight
                    text: tile.name
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    // Bold as the concept draws it, like the Network group's title.
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                LiveText {
                    id: value

                    x: tile.compact ? 0 : parent.width - width
                    y: tile.compact ? 22 : Math.round((parent.height - height) / 2)
                    size: 15
                    chars: tile.valueChars
                    align: tile.compact ? Text.AlignLeft : Text.AlignRight
                    text: tile.loading ? "" : tile.value
                }
            }

            Item {
                id: area

                width: parent.width
                height: tile.bodyHeight

                LoadingBar {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    visible: tile.loading
                    label: qsTrId("glances.tileFrame.loading")
                }
            }

            // Two lines in a narrow tile, so "54° smoothed, 4.2 GHz" never
            // cuts; its box keeps both lines' height from the start, so the
            // tile does not grow when the first sample fills it. Lines 16
            // tall at 11 px, the concept's.
            Text {
                width: parent.width
                height: (tile.compact ? 2 : 1) * lineHeight
                visible: tile.captioned
                elide: Text.ElideRight
                wrapMode: tile.compact ? Text.Wrap : Text.NoWrap
                maximumLineCount: tile.compact ? 2 : 1
                lineHeightMode: Text.FixedHeight
                lineHeight: Theme.fs(16)
                verticalAlignment: Text.AlignVCenter
                text: tile.loading ? "" : tile.caption
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
