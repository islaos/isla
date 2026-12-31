// The headset's equalizer: a preset picker read back from the values, over the bands.
import QtQuick
import qs.apps.settings.pages.headset.eq
import qs.control.parts
import qs.settings
import "eq/presets.js" as Presets

Group {
    id: group

    required property var headset
    required property var keys

    readonly property var control: headset?.controls.equalizer ?? null
    readonly property bool present: control !== null
    readonly property var values: control?.values ?? []
    readonly property var options: Presets.names(values.length).map(n => [n, Presets.word(n)])
    readonly property bool usable: present && (headset?.online ?? false)
    readonly property var presets: keys.group("eqPreset", usable ? 1 : 0, 1, () => {}, (i, dir) => {
        picker.move(dir);
        return true;
    })
    // Left and Right walk the bands; Up and Down are 1 dB on the one held.
    readonly property var bands: keys.group("eqBands", usable ? values.length : 0, values.length, () => {}, null, (i, key) => {
        if (key === Qt.Key_Left || key === Qt.Key_Right)
            return Math.max(0, Math.min(values.length - 1, i + (key === Qt.Key_Right ? 1 : -1)));
        graph.nudge(i, key === Qt.Key_Up ? 1 : -1);
        return i;
    })

    // All bands at once, whole dB.
    function write(next) {
        const whole = next.map(v => Math.round(Math.max(control.min, Math.min(control.max, v))));
        if (whole.some((v, i) => v !== values[i]))
            headset.set("equalizer", whole);
    }

    visible: present && progress > 0.001

    Caption {
        text: qsTrId("settings.headsetPage.equalizer")
    }

    Item {
        width: parent.width
        height: picker.height + 8

        Segmented {
            id: picker

            x: 12
            width: parent.width - 24
            fill: true
            tight: width < 500
            label: qsTrId("settings.headsetPage.equalizerPreset")
            options: group.options
            current: Presets.match(group.values)
            focused: group.keys.indexIn("eqPreset") === 0
            activeFocusOnTab: false
            // Custom has no curve of its own: it is what a dragged band reads as.
            onPicked: name => {
                if (name !== "custom")
                    group.write(Presets.curve(name, group.values.length));
            }
        }
    }

    Equalizer {
        id: graph

        control: group.control
        focusIndex: group.keys.indexIn("eqBands")
        onPicked: next => group.write(next)
    }
}
