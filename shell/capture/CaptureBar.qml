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
    readonly property var audioNames: ({
            none: "No sound",
            mic: "Microphone",
            system: "System audio",
            both: "System audio and mic"
        })
    readonly property var audioGlyphs: ({
            none: Theme.glyph.volumeOff,
            mic: Theme.glyph.microphone,
            system: Theme.glyph.volumeHigh,
            both: Theme.glyph.speakerMic
        })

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
    Accessible.name: "Capture"

    Segmented {
        anchors.verticalCenter: parent.verticalCenter
        label: "Capture"
        options: [["screenshot", "Screenshot", Theme.glyph.capture], ["record", "Record", Theme.glyph.recordCircle]]
        current: Capture.mode
        onPicked: value => bar.use(() => Capture.setMode(value))
    }

    Divider {
        anchors.verticalCenter: parent.verticalCenter
    }

    Repeater {
        model: bar.shots ? [["area", Theme.glyph.selectionDrag, "Area (Super+Shift+S)"], ["window", Theme.glyph.window, "Window (Alt+Print)"], ["monitor", Theme.glyph.monitor, "Monitor (Shift+Print)"]] : [["region", Theme.glyph.selectionDrag, "Region (Super+Shift+R)"], ["monitor", Theme.glyph.monitor, "Monitor (Super+Alt+R)"]]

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
        label: "Annotate the screen (Super+Shift+D)"
        onClicked: bar.use(Capture.annotate)
    }
    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: bar.shots
        glyph: Theme.glyph.eyedropper
        label: "Pick a color (Super+Shift+C)"
        onClicked: Capture.pickColor()
    }
    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: bar.shots
        glyph: Theme.glyph.textRecognition
        label: "Text from a region (Super+Shift+X)"
        on: Capture.target === "text"
        onClicked: bar.use(() => Capture.setTarget("text"))
    }

    // As wide as its longest choice (two glyphs, the label, the chevron),
    // so picking one never moves the bar.
    PillButton {
        id: audio

        anchors.verticalCenter: parent.verticalCenter
        visible: !bar.shots
        width: Math.ceil(longest.advanceWidth) + 32 + 8 + 8 + 16 + 24
        small: true
        glyph: bar.audioGlyphs[Recorder.audio] ?? Theme.glyph.volumeHigh
        trailing: Theme.glyph.chevronDown
        text: bar.audioNames[Recorder.audio] ?? ""
        onClicked: bar.use(() => bar.menu("audio", audio))

        TextMetrics {
            id: longest

            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            text: bar.audioNames.both
        }
    }

    Divider {
        anchors.verticalCenter: parent.verticalCenter
    }

    PillButton {
        id: options

        anchors.verticalCenter: parent.verticalCenter
        small: true
        trailing: Theme.glyph.chevronDown
        text: "Options"
        onClicked: bar.use(() => bar.menu("options", options))
    }

    // Record, 4 further out like Annotate's Done; Stop recording while one
    // runs.
    Item {
        anchors.verticalCenter: parent.verticalCenter
        visible: !bar.shots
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
            text: running ? "Stop recording" : "Record"
            available: running || (Recorder.phase === "idle" && (Capture.target === "monitor" || Capture.phase === "region"))
            onClicked: bar.use(running ? Capture.stopRecording : Capture.record)
        }
    }

    ToolButton {
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.close
        label: "Close"
        onClicked: Annotate.cancel()
    }
}
