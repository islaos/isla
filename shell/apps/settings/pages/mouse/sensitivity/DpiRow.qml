// The DPI number with the four presets at its end.
import QtQuick
import "dpi.js" as Dpi

Item {
    id: row

    required property var device
    property int travel: 0
    property bool numberFocused: false
    property bool presetsFocused: false
    readonly property var control: device?.controls.dpi ?? null
    readonly property var presets: Dpi.presets.filter(p => control && p >= control.min && p <= control.max)
    // The preset the keys' ring stands on.
    readonly property int chosen: Math.max(0, presets.indexOf(control?.value))

    signal leave

    function edit() {
        number.edit();
    }

    function stepPreset(dir) {
        const value = control.value;
        const to = dir > 0 ? presets.find(p => p > value) : presets.filter(p => p < value).pop();
        if (to !== undefined)
            device.set("dpi", to);
    }

    width: parent ? parent.width : 0
    implicitHeight: pills.y + pills.height + 4

    DpiNumber {
        id: number

        width: parent.width
        device: row.device
        travel: row.travel
        focused: row.numberFocused
        onLeave: row.leave()
    }

    DpiPresets {
        id: pills

        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 4
        presets: row.presets
        current: row.control?.value ?? 0
        focusAt: row.presetsFocused ? row.chosen : -1
        onPicked: value => row.device.set("dpi", value)
    }
}
