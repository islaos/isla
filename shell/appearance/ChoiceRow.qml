// An Appearance row: the glyph, a bold title over a dim line, a control at its end, and anything it shows under the text.
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "Row": min height 52, padding 8 12, gap 12; the 20 px glyph in
// a 24 px slot so text starts at 48; title 14 bold, line 12 dim, 4 apart,
// both elide. The row never lights: only its control takes the pointer.
// `trailing` is the control at the right; `below` sits under the text at
// x 48 (the swatches), 12 above the row's foot.
Item {
    id: row

    property string glyph
    property string title
    property string sub
    property color subColor: Theme.inkDim
    // The state.json key the control changes. Set by Nix (`byNix`), the row
    // says so and the control takes no input.
    property string nixKey
    property bool byNix: IslaState.nixSets(nixKey)
    readonly property string line: byNix ? qsTrId("appearance.choiceRow.setInTheNixConfiguration") : sub
    default property alias trailing: slot.data
    property alias below: under.data

    width: parent ? parent.width : 0
    implicitHeight: Math.max(52, text.height + 16, slot.height + 16) + (under.children.length > 0 ? under.height + 4 : 0)

    Glyph {
        x: 12
        y: Math.round((Math.max(52, text.height + 16, slot.height + 16) - height) / 2)
        width: 24
        size: 20
        color: Theme.ink
        text: row.glyph
        visible: row.glyph !== ""
    }

    Column {
        id: text

        x: row.glyph !== "" ? 48 : 12
        y: Math.round((Math.max(52, height + 16, slot.height + 16) - height) / 2)
        width: slot.x - 12 - x
        spacing: 4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.title
            textFormat: Text.PlainText
            maximumLineCount: 1
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            height: Theme.fs(18)
            verticalAlignment: Text.AlignVCenter
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: row.line !== ""
            text: row.line
            textFormat: Text.PlainText
            maximumLineCount: 1
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            height: Theme.fs(16)
            verticalAlignment: Text.AlignVCenter
            color: row.subColor
            renderType: Theme.textRendering
        }
    }

    Item {
        id: slot

        enabled: !row.byNix
        opacity: row.byNix ? 0.45 : 1
        x: row.width - 8 - width
        y: Math.round((Math.max(52, text.height + 16, height + 16) - height) / 2)
        width: childrenRect.width
        height: childrenRect.height
    }

    Item {
        id: under

        x: text.x
        y: Math.max(52, text.height + 16, slot.height + 16) - 4
        width: row.width - x - 12
        height: childrenRect.height + 12
    }
}
