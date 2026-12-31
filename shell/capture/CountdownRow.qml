// Capture's countdown in the pill: the timer glyph, "Screenshot in 3" (or Recording, Text) in a fixed width, and Cancel.
import QtQuick
import qs.annotate.toolbar
import qs.services.annotate
import qs.services.capture
import qs.services.state
import qs.ui

// 52 high as the bar it replaces, padding 0 8 0 16. The number changes
// once a second (Capture's Timer); the line keeps the width of its
// widest form, so the pill never resizes as it counts.
Row {
    id: row

    readonly property bool recording: Capture.mode === "record"
    readonly property bool text: Capture.target === "text"

    function line(seconds) {
        const sentence = recording ? qsTrId("capture.countdownRow.recordingIn") : text ? qsTrId("capture.countdownRow.textIn") : qsTrId("capture.countdownRow.screenshotIn");
        return sentence.arg(seconds);
    }

    height: 52
    leftPadding: 16
    rightPadding: 8
    spacing: 8

    Accessible.role: Accessible.StatusBar
    Accessible.name: qsTrId("capture.countdownRow.seconds").arg(row.line(Capture.left))

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 18
        color: Theme.inkDim
        text: Theme.glyph.timer
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.ceil(widest.advanceWidth)
        text: row.line(Capture.left)
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        renderType: Theme.textRendering

        TextMetrics {
            id: widest

            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            text: row.line(10)
        }
    }

    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.close
        label: qsTrId("capture.countdownRow.cancel")
        onClicked: Annotate.cancel()
    }
}
