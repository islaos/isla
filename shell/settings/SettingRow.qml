// One settings line: a bold title and a dim explanation, with its control at the right or below.
import QtQuick
import qs.services.state

// Gestures mock `.f-set-row`: at least 48 tall, padding 4 6 4 10, the
// title 13 bold, the line under it 12 dim in 16 px lines (the mock's 11.5
// at line height 1.4), the control 12 from the text.
// `stacked` puts the control under the text at full width (mock
// `.f-set-col`, bottom padding 8); `indent` is a sub-option (22 in);
// `off` fades the row to 45% (its control should be unavailable too).
Item {
    id: row

    property string title
    property string sub
    property bool stacked: false
    property bool indent: false
    property bool off: false
    // The state.json key the row changes. Set by Nix (`byNix`), the row
    // says so and takes no input.
    property string nixKey
    property bool byNix: IslaState.nixSets(nixKey)
    readonly property string line: byNix ? qsTrId("settings.settingRow.setInTheNixConfiguration") : sub
    default property alias control: slot.data

    readonly property int padLeft: indent ? 22 : 10
    readonly property real textHeight: text.implicitHeight

    width: parent ? parent.width : 0
    implicitHeight: stacked ? 4 + textHeight + 8 + slot.height + 8 : Math.max(48, 8 + textHeight, 8 + slot.height)
    opacity: off || byNix ? 0.45 : 1
    enabled: !byNix

    Column {
        id: text

        x: row.padLeft
        y: row.stacked ? 4 : Math.round((row.height - implicitHeight) / 2)
        width: (row.stacked ? row.width - 6 : slot.x - 12) - x
        spacing: 2

        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: row.title
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            // Qt gives the last line its natural height; every line is 16.
            height: lineCount * lineHeight
            // `row.line`: a bare `text` here is the Column's id, never "".
            visible: row.line !== ""
            wrapMode: Text.WordWrap
            lineHeightMode: Text.FixedHeight
            lineHeight: Math.round(16 * Theme.text)
            text: row.line
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Item {
        id: slot

        x: row.stacked ? row.padLeft : row.width - 6 - width
        y: row.stacked ? text.y + row.textHeight + 8 : Math.round((row.height - height) / 2)
        width: row.stacked ? row.width - 6 - row.padLeft : childrenRect.width
        height: childrenRect.height
    }
}
