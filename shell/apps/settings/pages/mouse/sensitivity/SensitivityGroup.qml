// Sensitivity: the DPI number with its presets and scale, then the report rate, dimmed while the mouse's own profile holds them.
import QtQuick
import qs.apps.settings.pages.mouse.art
import qs.control.parts
import qs.ui.motion

Group {
    id: group

    required property var device
    property int focusIndex: -1
    readonly property bool blocked: device?.blocked("dpi") ?? false
    readonly property bool hasDpi: device?.has("dpi") ?? false
    readonly property bool hasRate: device?.has("reportRate") ?? false
    // Keyboard stops: the number, the presets and the scale, then the rate.
    readonly property var stopList: (hasDpi ? ["number", "presets", "scale"] : []).concat(hasRate ? ["rate"] : [])
    readonly property int stops: blocked || !(device?.online ?? false) ? 0 : stopList.length
    readonly property string at: stopList[focusIndex] ?? ""

    function activate(i) {
        if (stopList[i] === "number")
            number.edit();
    }

    function adjust(i, dir) {
        const stop = stopList[i];
        if (stop === "presets")
            number.stepPreset(dir);
        else if (stop === "scale")
            scale.adjust(dir);
        else if (stop === "rate")
            rate.adjust(dir);
        else
            return false;
        return true;
    }

    signal leave

    HoverHandler {
        id: hover
    }

    Column {
        width: parent.width
        enabled: !group.blocked
        opacity: dim.value

        ValueSpring {
            id: dim

            target: group.blocked ? 0.34 : 1
            window: group.Window.window
        }

        Caption {
            text: qsTrId("settings.mousePage.sensitivity")
        }

        DpiRow {
            id: number

            visible: group.hasDpi
            device: group.device
            travel: scale.travelled
            numberFocused: group.at === "number"
            presetsFocused: group.at === "presets"
            onLeave: group.leave()
        }

        DpiScale {
            id: scale

            visible: group.hasDpi
            device: group.device
            focused: group.at === "scale"
        }

        RateRow {
            id: rate

            visible: group.hasRate
            device: group.device
            focused: group.at === "rate"
        }

        RateStrip {
            visible: group.hasRate && rate.hz > 0
            rate: rate.hz
            gate: MotionGate {
                item: group
                hovered: hover.hovered
                focused: group.focusIndex >= 0
                watched: group.device?.controls
            }
        }
    }
}
