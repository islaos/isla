// The System bubble: the chip glyph, the CPU busy share and a 34 x 14 line of its last samples over the accent at 16%.
import QtQuick
import qs.glances.system.parts
import qs.services.sampler
import qs.services.state
import qs.ui
import "format.js" as Format

// The concept's bubble (no temperature, which the pill row and the hub
// tile carry), centred so the bubble's padding is the same on both sides.
// Samples every 2 s while the bubble shows.
Item {
    id: mini

    implicitWidth: line.implicitWidth
    implicitHeight: 32

    SamplerWatch {
        active: mini.visible
        kinds: ["cpu"]
        interval: 2000
    }

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Theme.accent
            text: Theme.glyph.chip
        }
        LiveText {
            anchors.verticalCenter: parent.verticalCenter
            chars: 3.6
            align: Text.AlignLeft
            text: Format.percent(Sampler.cpu?.usage)
        }
        GraphSlot {
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 14
            history: Sampler.cpuHistory
            count: 16
            ceiling: Format.ceiling(Sampler.cpuHistory.peak, 25, 100)
            lineColor: Theme.accent
            fillColor: Qt.alpha(Theme.accent, 0.16)
        }
    }
}
