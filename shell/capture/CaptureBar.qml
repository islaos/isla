pragma ComponentBehavior: Bound

// Capture's bar in the pill: Screenshot or Record, what to take (Area, Window, Monitor; Region, Monitor), then Annotate, Pick a color and Text from a region, or the audio and Record (Stop recording while one runs), Options and Close.
import QtQuick
import QtQuick.Window
import qs.annotate.toolbar
import qs.control.parts
import qs.services.annotate
import qs.services.capture
import qs.services.recorder
import qs.services.state
import qs.settings

// The shape of Annotate's toolbar (HANDOFF "Beyond Noctalia", Annotate):
// 52 high, padding 0 8 0 12, items 4 apart, separators 8 clear on each
// side. Each target names its key in its accessible name; Monitor takes
// the shot at once, Area and Window wait for the screen, Region for the
// drag and then Record. Every click hands the keyboard back to the
// layer (Annotate.toolbarUsed), after the release.
Row {
    id: bar

    readonly property bool shots: Capture.mode === "screenshot"

    function use(action) {
        action();
        Annotate.toolbarUsed();
    }

    // A pick list under `item`: its centre on the monitor (the island's
    // window is centred on it).
    function menu(kind, item) {
        const p = item.mapToItem(null, item.width / 2, 0);
        Capture.openMenu(kind, (Screen.width - Window.width) / 2 + p.x);
    }

    height: 52
    leftPadding: 12
    rightPadding: 8
    spacing: 4

    Accessible.role: Accessible.ToolBar
    Accessible.name: qsTrId("capture.captureBar.capture")

    Segmented {
        anchors.verticalCenter: parent.verticalCenter
        label: qsTrId("capture.captureBar.capture")
        options: [["screenshot", qsTrId("capture.captureBar.screenshot"), Theme.glyph.capture], ["record", qsTrId("capture.captureBar.record"), Theme.glyph.recordCircle]]
        current: Capture.mode
        onPicked: value => bar.use(() => Capture.setMode(value))
    }

    Divider {
        anchors.verticalCenter: parent.verticalCenter
    }

    Repeater {
        model: bar.shots ? [["area", Theme.glyph.selectionDrag, IslaState.withKey(qsTrId("capture.captureBar.area"), "capture", true)], ["window", Theme.glyph.window, IslaState.withKey(qsTrId("capture.captureBar.window"), "shot-window")], ["monitor", Theme.glyph.monitor, IslaState.withKey(qsTrId("capture.captureBar.monitor"), "shot-monitor")]] : [["region", Theme.glyph.selectionDrag, IslaState.withKey(qsTrId("capture.captureBar.region"), "record-region")], ["monitor", Theme.glyph.monitor, IslaState.withKey(qsTrId("capture.captureBar.monitor"), "record-monitor")]]

        ToolButton {
            required property var modelData

            y: (bar.height - height) / 2
            glyph: modelData[1]
            label: modelData[2]
            on: Capture.target === modelData[0]
            available: bar.shots || Recorder.phase === "idle"
            onClicked: bar.use(() => Capture.setTarget(modelData[0]))
        }
    }

    Divider {
        anchors.verticalCenter: parent.verticalCenter
    }

    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: bar.shots
        glyph: Theme.glyph.pen
        label: IslaState.withKey(qsTrId("capture.captureBar.annotateTheScreen"), "annotate") // i18n: not text
        onClicked: bar.use(Capture.annotate)
    }
    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: bar.shots
        glyph: Theme.glyph.eyedropper
        label: IslaState.withKey(qsTrId("capture.captureBar.pickAColor"), "color") // i18n: not text
        onClicked: Capture.pickColor()
    }
    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: bar.shots
        glyph: Theme.glyph.textRecognition
        label: IslaState.withKey(qsTrId("capture.captureBar.textFromARegion"), "text") // i18n: not text
        on: Capture.target === "text"
        onClicked: bar.use(() => Capture.setTarget("text"))
    }

    CaptureAudio {
        id: audio

        anchors.verticalCenter: parent.verticalCenter
        visible: !bar.shots
        onClicked: bar.use(() => bar.menu("audio", audio))
    }

    Divider {
        anchors.verticalCenter: parent.verticalCenter
    }

    PillButton {
        id: options

        anchors.verticalCenter: parent.verticalCenter
        small: true
        trailing: Theme.glyph.chevronDown
        text: qsTrId("capture.captureBar.options")
        onClicked: bar.use(() => bar.menu("options", options))
    }

    CaptureRecord {
        anchors.verticalCenter: parent.verticalCenter
        visible: !bar.shots
        onUsed: action => bar.use(action)
    }

    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.close
        label: qsTrId("capture.captureBar.close")
        onClicked: Annotate.cancel()
    }
}
