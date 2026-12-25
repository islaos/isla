pragma ComponentBehavior: Bound

// The System card's temperatures: CPU (smoothed), GPU, NVMe and the GPU's power, spread evenly across one line.
import QtQuick
import qs.glances.system.parts
import qs.services.sampler
import qs.services.state
import qs.ui
import "../format.js" as Format

// HANDOFF slice 6: padding 16; each a 12 dim label and its value in ink,
// in fixed boxes (temperatures 2.8 ch, power 5.6 ch: "120 W" with its space), so the spacing is
// computed once from the labels and never moves with the numbers. The GPU
// pair shows only with a GPU, NVMe only where the helper found one.
Block {
    id: group

    readonly property var readings: [
        {
            // i18n: not text
            label: "CPU",
            value: Format.degrees(Sampler.cpu?.temp),
            chars: 2.8,
            shown: true
        },
        {
            // i18n: not text
            label: "GPU",
            value: Format.degrees(Sampler.gpuNow?.temp),
            chars: 2.8,
            shown: Sampler.gpu
        },
        {
            // i18n: not text
            label: "NVMe",
            value: Format.degrees(Sampler.sensors?.nvme),
            chars: 2.8,
            shown: Sampler.sensors === null || Sampler.sensors.nvme !== null
        },
        {
            // i18n: not text
            label: "GPU",
            value: Format.watts(Sampler.gpuNow?.power),
            chars: 5.6,
            shown: Sampler.gpu
        }
    ]

    topPadding: 16
    bottomPadding: 16

    Item {
        width: parent.width
        height: line.height

        Glyph {
            id: mark

            anchors.verticalCenter: parent.verticalCenter
            size: 14
            color: Theme.inkDim
            text: Theme.glyph.thermometer
        }

        Row {
            id: line

            readonly property real used: {
                let sum = 0;
                for (let i = 0; i < count.count; i++) {
                    const it = count.itemAt(i);
                    if (it && it.visible)
                        sum += it.implicitWidth;
                }
                return sum;
            }
            readonly property int shown: group.readings.filter(r => r.shown).length

            x: mark.width + 4
            width: parent.width - x
            spacing: shown > 1 ? Math.max(8, (width - used) / (shown - 1)) : 0

            Repeater {
                id: count

                model: 4

                delegate: Row {
                    id: reading

                    required property int index
                    readonly property var entry: group.readings[index]

                    visible: entry.shown
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: reading.entry.label
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12)
                        color: Theme.inkDim
                        renderType: Theme.textRendering
                    }
                    LiveText {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 12
                        chars: reading.entry.chars
                        text: reading.entry.value
                    }
                }
            }
        }
    }
}
