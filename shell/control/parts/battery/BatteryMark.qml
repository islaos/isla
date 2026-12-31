// A device's battery on its row: a 24 x 12 outline with its cap, filled in the success color (warning when low), and the percentage in tabular digits; a bolt while it charges.
import QtQuick
import QtQuick.Window
import qs.services.state
import qs.ui

// HANDOFF "Slice 3": outline 1.5 px `inkDim`, radius 4, the fill inset
// 1.5 px in `success`, a 2 x 4 cap 2 px off its right edge; the value in a
// box 4.2 digits wide, right aligned, so it never moves its neighbours.
// `level` is 0 to 1; `low` at 15% or under unless it charges. A new level
// springs the fill and counts the number; plugging in pops the bolt and
// runs the sheen once over (BatteryCell).
Row {
    id: mark

    property real level: 0
    property bool charging: false
    readonly property bool low: !charging && level <= 0.15
    readonly property real clamped: Math.max(0, Math.min(1, level))
    // Set once shown, so a device already charging does not play the plug in.
    property bool ready: false

    spacing: 8

    Accessible.role: Accessible.StaticText
    Accessible.name: qsTrId("control.batteryMark.battery").arg(Math.round(clamped * 100) + "%")

    Component.onCompleted: ready = true
    onChargingChanged: {
        if (!charging)
            cell.stopShine();
        else if (ready)
            cell.shine();
    }

    Spring {
        id: shownLevel

        target: mark.clamped
        response: 0.44
        dampingFraction: 0.74
        epsilon: 0.002
        window: mark.Window.window
    }

    Spring {
        id: pop

        target: mark.charging ? 1 : 0.4
        response: 0.5
        dampingFraction: 0.72
        epsilon: 0.005
        window: mark.Window.window
    }

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        visible: opacity > 0
        opacity: mark.charging ? 1 : 0
        scale: pop.value
        size: 13
        text: String.fromCodePoint(0xF140B) // nf-md-lightning_bolt
        color: Theme.success

        Behavior on opacity {
            enabled: !mark.charging && !Theme.reducedMotion

            NumberAnimation {
                duration: 130
            }
        }
    }

    BatteryCell {
        id: cell

        anchors.verticalCenter: parent.verticalCenter
        level: shownLevel.value
        fill: mark.low ? Theme.warning : Theme.success
    }

    Text {
        id: percent

        anchors.verticalCenter: parent.verticalCenter
        width: Math.ceil(digits.advanceWidth * 4.2)
        horizontalAlignment: Text.AlignRight
        text: Math.round(Math.max(0, Math.min(1, shownLevel.value)) * 100) + "%"
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.features: {
            "tnum": 1
        }
        font.weight: mark.low ? Font.Bold : Font.Normal
        color: mark.low ? Theme.warning : Theme.inkDim
        renderType: Theme.textRendering

        TextMetrics {
            id: digits

            font: percent.font
            text: "0"
        }
    }
}
