// Capture's Record button, 4 further out like Annotate's Done; Stop recording while one runs.
import QtQuick
import qs.control.parts
import qs.services.capture
import qs.services.recorder
import qs.services.state

Item {
    id: root

    // Runs `action` as a bar click: the keyboard goes back to the layer after it.
    signal used(var action)

    width: record.width + 4
    height: record.height

    PillButton {
        id: record

        readonly property bool running: Recorder.recording

        x: 4
        small: true
        primary: !running
        danger: running
        glyph: running ? Theme.glyph.stop : Theme.glyph.recordCircle
        text: running ? qsTrId("capture.captureRecord.stopRecording") : qsTrId("capture.captureRecord.record")
        available: running || (Recorder.phase === "idle" && (Capture.target === "monitor" || Capture.phase === "region"))
        onClicked: root.used(running ? Capture.stopRecording : Capture.record)
    }
}
