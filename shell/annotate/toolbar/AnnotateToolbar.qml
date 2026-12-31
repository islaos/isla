pragma ComponentBehavior: Bound

// Annotate's toolbar in the pill: Pen, Highlighter, Arrow, Box, Text, Pixelate and Eraser, the four ink colors, Freeze the screen, Crop, Undo, Copy and Done.
import QtQuick
import qs.control.parts
import qs.services.annotate
import qs.services.state

// HANDOFF "Beyond Noctalia", Annotate (the concept's `.ann`): 52 high,
// padding 0 8 0 12, items 4 apart; separators 8 clear on each side; the
// colors 4 in from their slots; Copy and Done 4 further apart. Nothing
// takes a click while Copy or Done flatten (`busy`), without dimming for
// that blink. Copy says Copied for a moment in the same width. Every
// click also tells the drawing layer to take the keyboard back (`use`),
// once the button is let go, so the focus never moves between a press
// and its release.
Row {
    id: bar

    readonly property bool busy: Annotate.phase !== "drawing"
    readonly property var tools: [["pen", Theme.glyph.pen, 0], ["marker", Theme.glyph.marker, 1], ["arrow", Theme.glyph.arrowTopRight, 2], ["box", Theme.glyph.rectangleOutline, 3], ["text", Theme.glyph.formatText, 4], ["pixelate", Theme.glyph.pixelate, 5], ["eraser", Theme.glyph.eraser, 6]] // i18n: not text

    function use(action) {
        action();
        Annotate.toolbarUsed();
    }

    height: 52
    leftPadding: 12
    enabled: !busy
    rightPadding: 8
    spacing: 4

    Accessible.role: Accessible.ToolBar
    Accessible.name: qsTr("Annotate the screen")

    Repeater {
        model: bar.tools

        ToolButton {
            required property var modelData

            anchors.verticalCenter: parent.verticalCenter
            glyph: modelData[1]
            // Here, not in `tools`: a change of language keeps the buttons.
            label: [qsTr("Pen"), qsTr("Highlighter"), qsTr("Arrow"), qsTr("Box"), qsTr("Text"), qsTr("Pixelate"), qsTr("Eraser")][modelData[2]]
            on: Annotate.tool === modelData[0]
            onClicked: bar.use(() => Annotate.setTool(modelData[0]))
        }
    }

    Divider {
        anchors.verticalCenter: parent.verticalCenter
    }

    Repeater {
        model: Annotate.colors.length

        ColorDot {
            required property int index

            anchors.verticalCenter: parent.verticalCenter
            tint: Annotate.colors[index]
            label: [qsTr("Coral"), qsTr("Blue"), qsTr("Green"), qsTr("White")][index]
            on: Annotate.color === index
            onClicked: bar.use(() => Annotate.setColor(index))
        }
    }

    Divider {
        anchors.verticalCenter: parent.verticalCenter
    }

    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.snowflake
        label: qsTr("Freeze the screen")
        on: Annotate.frozen
        available: Annotate.file === "" && (!Annotate.frozen || Annotate.canThaw)
        onClicked: bar.use(Annotate.toggleFreeze)
    }

    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.crop
        label: qsTr("Crop")
        onClicked: bar.use(Annotate.beginCrop)
    }

    RoundButton {
        readonly property bool any: Annotate.strokes > 0 || Annotate.crops.length > 0

        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.undo
        label: qsTr("Undo")
        enabled: any
        opacity: any ? 1 : 0.34
        onClicked: bar.use(Annotate.undo)
    }

    TextMetrics {
        id: copiedWidth

        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        text: qsTr("Copied")
    }

    // Copy and Done sit 4 further out than the rest.
    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: copy.width + 4
        height: copy.height

        PillButton {
            id: copy

            x: 4
            width: Math.max(implicitWidth, Math.ceil(copiedWidth.advanceWidth) + 16 + 8 + 24)
            small: true
            glyph: Annotate.copied ? Theme.glyph.check : Theme.glyph.copy
            text: Annotate.copied ? qsTr("Copied") : qsTr("Copy")
            onClicked: bar.use(Annotate.copy)
        }
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: done.width + 4
        height: done.height

        PillButton {
            id: done

            x: 4
            small: true
            primary: true
            text: qsTr("Done")
            onClicked: Annotate.done()
        }
    }
}
