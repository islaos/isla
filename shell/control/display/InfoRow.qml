// A Display page row that only informs: the glyph slot, a bold title over a dim line, and whatever control sits at its end; it never lights.
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "Row" without hover (concept `.row.is-static`): min height 52,
// the 20 px glyph in a 24 px slot (none leaves the text at 12, or at 48
// with `indent`, under the row above's), title 14 bold, line 12, 4 apart,
// both eliding before the trailing control (its children, right aligned
// 12 in).
Item {
    id: row

    property string glyph
    property color glyphColor: Theme.ink
    property string title
    property string sub
    property color subColor: Theme.inkDim
    property bool indent: false
    // As ChoiceRow's: set by Nix, the row says so and its control takes no
    // input.
    property string nixKey
    property bool byNix: IslaState.nixSets(nixKey)
    readonly property string line: byNix ? qsTrId("control.infoRow.setInTheNixConfiguration") : sub
    default property alias trailing: trail.data
    // Puts the control on a line of its own when it would cut the title
    // (a longer language).
    property bool wraps: false
    // Lets the line take a second one rather than be cut; with `wraps`, a
    // control that would leave it under 190 goes below.
    property bool wrapsSub: false
    readonly property real beside: width - trail.width - 20 - text.x
    readonly property bool wrapped: wraps && (heading.implicitWidth > beside || (wrapsSub && beside < 190))

    width: parent ? parent.width : 0
    implicitHeight: wrapped ? text.height + trail.height + 24 : Math.max(52, text.height + 16)

    Accessible.role: Accessible.StaticText
    Accessible.name: row.title + (row.line !== "" ? ", " + row.line : "")

    Glyph {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: row.glyph !== ""
        width: 24
        size: 20
        color: row.glyphColor
        text: row.glyph
    }

    Column {
        id: text

        x: row.glyph !== "" || row.indent ? 48 : 12
        y: row.wrapped ? 8 : (row.height - height) / 2
        height: row.line !== "" ? implicitHeight : Theme.fs(18)
        width: (trail.width > 0 && !row.wrapped ? trail.x - 8 : row.width - 12) - x
        spacing: 4

        Text {
            id: heading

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
            visible: text !== ""
            text: row.line
            textFormat: Text.PlainText
            maximumLineCount: row.wrapsSub ? 2 : 1
            wrapMode: row.wrapsSub ? Text.WordWrap : Text.NoWrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: row.subColor
            height: row.wrapsSub ? implicitHeight : Theme.fs(16)
            verticalAlignment: Text.AlignVCenter
            renderType: Theme.textRendering
        }
    }

    Item {
        id: trail

        enabled: !row.byNix
        opacity: row.byNix ? 0.45 : 1
        // A control below a wrapping line starts where the text does.
        x: row.wrapped && row.wrapsSub ? text.x : row.width - width - 12
        y: row.wrapped ? text.y + text.height + 8 : (row.height - height) / 2
        width: childrenRect.width
        height: childrenRect.height
    }
}
