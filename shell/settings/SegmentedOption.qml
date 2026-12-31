pragma ComponentBehavior: Bound

// One option of a Segmented control: its optional glyph and label, sized for the bold label, with a hover fill and a click that asks to pick it.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// `modelData` is [value, label] or [value, label, glyph]; `on` marks the
// chosen one; `picked(value)` asks the owner to store it.
Item {
    id: option

    required property var modelData
    required property int index
    property bool on: false
    property bool available: true
    property int pad: 12
    // A width the control gives (0: its own).
    property real share: 0
    readonly property string glyph: option.modelData[2] ?? ""

    signal picked(var value)

    // Sized for the bold label, so choosing never moves the others.
    width: share > 0 ? share : Math.ceil(bold.advanceWidth) + 2 * pad + (option.glyph !== "" ? 24 : 0)
    height: 28

    Accessible.role: Accessible.PageTab
    Accessible.name: option.modelData[1]
    Accessible.selected: option.on
    Accessible.onPressAction: option.picked(option.modelData[0])

    HoverFill {
        radius: 14
        color: Theme.fillHover
        under: Theme.well.a < 1 ? Theme.well : "transparent"
        on: !option.on && mouse.hot
    }

    Row {
        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: option.glyph !== ""
            size: 16
            color: option.on ? Theme.accent : Theme.inkDim
            text: option.glyph
        }
        Text {
            id: text

            anchors.verticalCenter: parent.verticalCenter
            text: option.modelData[1]
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: option.on ? Font.Bold : Font.Normal
            color: option.on ? Theme.ink : Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    TextMetrics {
        id: bold

        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        text: option.modelData[1]
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        enabled: option.available
        cursorShape: Qt.PointingHandCursor
        onClicked: option.picked(option.modelData[0])
    }
}
