pragma ComponentBehavior: Bound

// The Sound page's Output or Input group: the device in use, its pick list, its mute button, slider and value, and for the input the level meter.
import QtQuick
import qs.control.parts
import qs.services.audio
import qs.services.state
import qs.services.system
import qs.ui

// HANDOFF "Sound page". The device row opens the pick list (padding 4,
// radius 14, fill; rows radius 10, 48 high, the current one with an
// accent check), its height on the list spring (0.3 / 0.82). Choosing
// closes it; an output also toasts "Sound plays on {device}". Keyboard
// stops: the device row, the pick rows while open, mute, the slider.
Group {
    id: group

    required property var view
    property bool input: false
    property int focusIndex: -1
    property bool open: false

    readonly property var nodes: input ? Audio.inputs : Audio.outputs
    readonly property var current: input ? Audio.input : Audio.output
    readonly property bool ready: current !== null && current.audio !== null
    readonly property bool muted: ready && current.audio.muted
    readonly property real level: ready ? Math.min(1, current.audio.volume) : 0
    readonly property int picks: open ? nodes.length : 0
    readonly property int stops: 1 + picks + (ready ? 2 : 0)

    function activate(i) {
        if (i === 0)
            open = !open;
        else if (i <= picks)
            choose(nodes[i - 1]);
        else if (i === picks + 1)
            toggleMute();
    }

    function adjust(i, dir) {
        if (i !== picks + 2)
            return false;
        levelRow.step(dir);
        return true;
    }

    // Closing the list drops its rows: the keys go back to the device row
    // rather than land on whatever now sits at their index (Mute).
    function choose(node) {
        open = false;
        view.keys.index = 0;
        if (input) {
            Audio.setInput(node);
        } else {
            Audio.setOutput(node);
            view.toast("Sound plays on " + Audio.name(node));
        }
    }

    function toggleMute() {
        if (ready)
            current.audio.muted = !muted;
    }

    function setLevel(v) {
        if (!ready)
            return;
        current.audio.volume = v;
        if (muted && v > 0)
            current.audio.muted = false;
    }

    function glyphOf(node) {
        return Theme.glyph[Audio.glyph(node, input)];
    }

    Caption {
        text: group.input ? "Input" : "Output"
    }

    ListRow {
        glyph: group.current ? group.glyphOf(group.current) : (group.input ? Theme.glyph.microphoneOff : Theme.glyph.volumeOff)
        glyphColor: group.current ? Theme.accent : Theme.ink
        title: group.current ? Audio.name(group.current) : group.input ? "No input" : "No output"
        sub: group.current ? Audio.detail(group.current, group.input) : ""
        trail: group.nodes.length < 2 ? "" : group.open ? Theme.glyph.chevronUp : Theme.glyph.chevronDown
        focused: group.focusIndex === 0
        onClicked: group.open = !group.open
    }

    Item {
        width: parent.width
        height: drop.value
        clip: true
        visible: height > 0.5

        Spring {
            id: drop

            target: group.open ? pick.height + 8 : 0
            response: 0.3
            dampingFraction: 0.82
            epsilon: 0.5
            window: group.Window.window
        }

        Rectangle {
            id: pick

            width: parent.width
            height: pickColumn.implicitHeight + 8
            radius: 14
            color: Theme.fill

            Accessible.role: Accessible.List
            Accessible.name: group.input ? "Input" : "Output"

            Column {
                id: pickColumn

                x: 4
                y: 4
                width: parent.width - 8

                Repeater {
                    model: group.nodes

                    delegate: ListRow {
                        required property var modelData
                        required property int index

                        compact: true
                        glyph: group.glyphOf(modelData)
                        title: Audio.name(modelData)
                        sub: Audio.detail(modelData, group.input)
                        selected: modelData === group.current
                        trail: selected ? Theme.glyph.check : ""
                        trailColor: Theme.accent
                        focused: group.focusIndex === index + 1
                        onClicked: group.choose(modelData)
                    }
                }
            }
        }
    }

    SliderRow {
        id: levelRow

        readonly property int stop: group.focusIndex - group.picks - 1

        visible: group.ready
        glyph: group.input ? (group.muted ? Theme.glyph.microphoneOff : Theme.glyph.microphone) : SystemStatus.volumeGlyph
        glyphColor: group.muted ? Theme.danger : Theme.ink
        buttonLabel: group.muted ? "Unmute" : "Mute"
        sliderLabel: group.input ? "Input volume" : "Output volume"
        value: group.muted ? 0 : group.level
        valueText: group.muted ? "Muted" : Math.round(group.level * 100) + "%"
        focusedPart: ["button", "slider"][stop] ?? ""
        onButtonClicked: group.toggleMute()
        onMoved: v => group.setLevel(v)
    }

    // Only the input has a meter: the output group never creates one, so
    // no peak stream ever captures the speakers. The Loader takes no size
    // of its own (it would stretch the meter to it); its slot is 16 tall.
    Item {
        width: parent.width
        height: 16
        visible: group.input && group.ready

        Loader {
            x: 48
            width: parent.width - 48 - 72
            active: group.input

            sourceComponent: LevelMeter {
                node: group.current
                live: group.view.shown && group.shown && !group.muted
            }
        }
    }
}
