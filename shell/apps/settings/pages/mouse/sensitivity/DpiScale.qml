pragma ComponentBehavior: Bound

// The DPI slider on a log scale, with the values marked under it.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui.motion
import "dpi.js" as Dpi

// The spring follows the pointer and the keys; a preset or a read back
// travels, and `travelled` is the value on the way.
Item {
    id: scale

    required property var device
    property bool focused: false
    readonly property var control: device?.controls.dpi ?? null
    readonly property real min: control?.min ?? 100
    readonly property real max: control?.max ?? 100
    readonly property int value: control?.value ?? 0
    readonly property int travelled: travel.moving ? Dpi.at(travel.value, min, max) : value

    function ask(next) {
        own.restart();
        device.set("dpi", next);
    }

    function adjust(dir) {
        ask(Dpi.next(value, dir, min, max));
    }

    width: parent ? parent.width : 0
    implicitHeight: 48

    Timer {
        id: own

        interval: 600
    }

    ValueSpring {
        id: travel

        target: Dpi.share(scale.value, scale.min, scale.max)
        follow: slider.pressed || own.running
        window: scale.Window.window
    }

    Slider {
        id: slider

        x: 4
        width: scale.width - 8
        wheels: false
        value: travel.value
        label: qsTrId("settings.mousePage.dpiValue").arg(scale.value)
        focused: scale.focused
        onMoved: v => scale.ask(Dpi.at(v, scale.min, scale.max))
    }

    Repeater {
        model: Dpi.marks.filter(m => m >= scale.min && m <= scale.max)

        delegate: Text {
            required property int modelData

            // Under the thumb's place for it, kept inside the track.
            x: Math.max(12, Math.min(scale.width - 12 - width, 12 + Dpi.share(modelData, scale.min, scale.max) * (scale.width - 24) - width / 2))
            y: 26
            text: modelData
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
