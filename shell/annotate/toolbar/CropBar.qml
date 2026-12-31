// Crop's bar in the pill: the crop glyph, the ratio (Free, 16:9, 4:3, 1:1), the size in pixels, Cancel and Apply.
import QtQuick
import qs.control.parts
import qs.services.annotate
import qs.services.state
import qs.settings

// Annotate's toolbar shape (52 high, padding 0 8 0 12, items 4 apart,
// separators 8 clear). The frame itself is on the layer (Selection);
// the size here is the PNG's, in a fixed width, and follows each release
// of a handle. Enter applies and Esc cancels on the layer too.
Row {
    id: bar

    function use(action) {
        action();
        Annotate.toolbarUsed();
    }

    height: 52
    leftPadding: 12
    rightPadding: 8
    spacing: 4

    Accessible.role: Accessible.ToolBar
    Accessible.name: qsTr("Crop")

    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.crop
        label: qsTr("Crop")
        on: true
    }

    Divider {
        anchors.verticalCenter: parent.verticalCenter
    }

    Segmented {
        anchors.verticalCenter: parent.verticalCenter
        label: qsTr("Ratio")
        options: [[0, qsTr("Free")], [16 / 9, "16:9"], [4 / 3, "4:3"], [1, "1:1"]]
        current: Annotate.cropRatio
        onPicked: value => bar.use(() => Annotate.cropRatio = value)
    }

    Divider {
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.ceil(widest.advanceWidth)
        horizontalAlignment: Text.AlignHCenter
        text: Math.round(Annotate.cropDraft.width * Annotate.scale) + " × " + Math.round(Annotate.cropDraft.height * Annotate.scale)
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering

        TextMetrics {
            id: widest

            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            text: "00000 × 00000"
        }
    }

    Divider {
        anchors.verticalCenter: parent.verticalCenter
    }

    PillButton {
        anchors.verticalCenter: parent.verticalCenter
        small: true
        text: qsTr("Cancel")
        onClicked: bar.use(Annotate.cancelCrop)
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: apply.width + 4
        height: apply.height

        PillButton {
            id: apply

            x: 4
            small: true
            primary: true
            glyph: Theme.glyph.check
            text: qsTr("Apply")
            onClicked: bar.use(Annotate.applyCrop)
        }
    }
}
