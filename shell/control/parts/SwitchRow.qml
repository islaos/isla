// A Control center row with a switch: the glyph, a bold title over its state line, and the settings switch at its end; the row itself never lights.
import QtQuick
import qs.services.state
import qs.settings
import qs.ui

// HANDOFF "Row" with a trailing "Switch" (settings/Toggle, 36 x 22). Only
// the switch takes the pointer, so hovering the row changes nothing. Off
// its `available` it fades to 0.34 and ignores input. `focused` shows the
// keyboard ring around the switch; flip() is its click.
Item {
    id: row

    property string glyph
    property color glyphColor: Theme.ink
    property string title
    property string sub
    property color subColor: Theme.inkDim
    property bool checked: false
    property bool available: true
    property bool focused: false
    // The state.json key the switch changes. Set by Nix (`byNix`), the row
    // says so and the switch takes no input.
    property string nixKey
    property bool byNix: IslaState.nixSets(nixKey)
    readonly property bool usable: available && !byNix

    signal toggled(bool value)

    function flip() {
        if (usable)
            toggle.flip();
    }

    width: parent ? parent.width : 0
    implicitHeight: Math.max(52, text.height + 16)

    Glyph {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        size: 20
        color: row.glyphColor
        text: row.glyph
    }

    Column {
        id: text

        // Without a glyph the text takes its slot (the recolor rows).
        x: row.glyph !== "" ? 48 : 12
        anchors.verticalCenter: parent.verticalCenter
        width: toggle.x - 8 - x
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
            visible: text !== ""
            text: row.byNix ? qsTrId("control.switchRow.setInTheNixConfiguration") : row.sub
            textFormat: Text.PlainText
            maximumLineCount: 1
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: row.subColor
            height: Theme.fs(16)
            verticalAlignment: Text.AlignVCenter
            renderType: Theme.textRendering
        }
    }

    Toggle {
        id: toggle

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        checked: row.checked
        available: row.usable
        label: row.title
        opacity: row.usable ? 1 : 0.34
        activeFocusOnTab: false
        onToggled: value => row.toggled(value)

        Ring {
            shown: row.focused && row.usable
            cornerRadius: 11
        }
    }
}
