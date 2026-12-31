// The screen recorder's row in the pill: the 8 px danger dot, the elapsed time, "DP-2, with mic" dim and the stop button; "Saving" while the file is finalized.
import QtQuick
import qs.glances.kit
import qs.glances.parts
import qs.services.recorder
import qs.services.state
import qs.ui

// HANDOFF "Beyond Noctalia", Screen recorder glance: 32 tall, padding 0 8
// 0 14, 8 between. The elapsed time sits in its fixed box (Elapsed), so
// the pill keeps its width as the seconds pass; a click elsewhere on the
// row opens its quick actions (RecorderGlance).
GlanceRow {
    id: row

    readonly property bool saving: Recorder.phase === "stopping"

    springSize: true
    implicitWidth: 14 + line.implicitWidth + 8
    implicitHeight: 32

    Row {
        id: line

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: Theme.danger
        }
        Elapsed {
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            size: 13
            color: Theme.inkDim
            text: row.saving ? qsTrId("glances.recorderRow.saving") : Recorder.line
            textFormat: Text.PlainText
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 24
            glyphSize: 13
            quiet: true
            available: !row.saving
            label: qsTrId("glances.recorderRow.stopRecording")
            glyph: Theme.glyph.stop
            onClicked: Recorder.stop()
        }
    }
}
