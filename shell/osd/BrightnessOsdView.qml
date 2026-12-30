// Brightness OSD activity: a monitor's DDC/CI level, with its name, on that monitor, after a brightness key or IPC call.
import QtQuick
import qs.pill
import qs.services.display
import qs.services.state
import qs.services.system
import qs.ui

// HANDOFF "OSDs", brightness: the 18 px `brightness` glyph, a 140 x 4 bar,
// the value (13 bold, 4.2 digits wide) and the monitor ("DP-2") in 12 dim.
// It shows the target level at once; the DDC write follows behind it.
// Shown 1.8 s from the last change (Osd), on the monitor that changed.
Activity {
    id: osd

    required property string screenName

    readonly property var monitor: Ddc.monitors.find(m => m.name === screenName) ?? null
    readonly property real level: monitor ? monitor.value / 100 : 0

    name: "brightness" // i18n: not text
    priority: 40
    // Only with a known level: a key before the first read shows it once
    // the read lands (within the OSD's hold), never a 0% first.
    wanted: Osd.kind === "brightness" && Osd.screen === screenName && monitor !== null && monitor.known
    radius: implicitHeight / 2
    implicitWidth: 16 + row.implicitWidth + 20
    implicitHeight: 40

    Spring {
        id: fill

        target: osd.level
        response: 0.3
        dampingFraction: 0.86
        epsilon: 0.001
        window: osd.Window.window
    }

    Reveal {
        anchors.fill: parent
        shown: osd.shown
        delay: 80
        fromScale: 0.92

        Row {
            id: row

            x: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 18
                color: Theme.ink
                text: Theme.glyph.brightness
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 140
                height: 4
                radius: 2
                color: Theme.fillHover

                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, fill.value))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.ink
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.ceil(digits.advanceWidth * 4.2)
                horizontalAlignment: Text.AlignRight
                text: Math.round(osd.level * 100) + "%"
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                font.features: {
                    "tnum": 1
                }
                color: Theme.ink
                renderType: Theme.textRendering
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: osd.screenName
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }

    // One tabular digit's width at the value's size, for its 4.2 ch box.
    TextMetrics {
        id: digits

        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        text: "0"
    }
}
