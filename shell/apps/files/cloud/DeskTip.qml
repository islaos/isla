// A hover card or drop label for a sidebar row or a badge, drawn on the Desk so no clipped list cuts it.
import QtQuick
import qs.services.state

// A tip for `target`, put on the Desk itself while `shown` (a list or the
// sidebar clips its rows; the Desk does not), at `dx`, `dy` in the
// target's coordinates, kept inside the Desk. A card: a bold first line
// over the body (`text` is "Title\nBody"). With `label` it is the accent
// drop label instead: one bold line.
Rectangle {
    id: tip

    required property Item desk
    required property Item target
    property bool shown: false
    property string text: ""
    property bool label: false
    property real dx: 0
    property real dy: 0
    readonly property int cut: text.indexOf("\n")
    readonly property point at: shown ? target.mapToItem(desk, dx, dy) : Qt.point(0, 0)

    parent: shown ? desk : target
    visible: shown && text !== ""
    z: 95
    x: Math.max(8, Math.min(at.x, desk.width - width - 8))
    y: Math.max(8, Math.min(at.y, desk.height - height - 8))
    width: label ? title.implicitWidth + 20 : 300
    height: column.implicitHeight + (label ? 12 : 24)
    radius: label ? 10 : 16
    color: label ? Theme.accent : Theme.overlay
    border.width: label ? 0 : 1
    border.color: Theme.line

    Column {
        id: column

        x: tip.label ? 10 : 14
        y: tip.label ? 6 : 12
        width: tip.width - 2 * x
        spacing: 4

        Text {
            id: title

            width: tip.label ? implicitWidth : parent.width
            text: tip.cut < 0 ? tip.text : tip.text.slice(0, tip.cut)
            wrapMode: tip.label ? Text.NoWrap : Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(tip.label ? 12 : 13)
            font.weight: Font.Bold
            color: tip.label ? Theme.inkOnAccent : Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            visible: tip.cut >= 0
            text: tip.cut < 0 ? "" : tip.text.slice(tip.cut + 1)
            wrapMode: Text.Wrap
            lineHeight: 1.2
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
