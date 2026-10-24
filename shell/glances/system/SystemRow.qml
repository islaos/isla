// The System row in the pill: the CPU glyph, its busy share, a line of its last 16 samples and its smoothed temperature.
import QtQuick
import qs.glances.kit
import qs.glances.system.parts
import qs.services.sampler
import qs.services.state
import qs.ui
import "format.js" as Format

// HANDOFF slice 6: 32 tall, padding 0 14, 8 between; the percentage
// 14 bold in a 4.2 ch box, the line 44 x 16 over the accent at 16%, the
// temperature dim in 2.8 ch. Samples every 2 s while the row is on
// screen, nothing otherwise.
GlanceRow {
    id: row

    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    SamplerWatch {
        active: row.visible
        kinds: ["cpu"]
        interval: 2000
    }

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Theme.accent
            text: Theme.glyph.cpu
        }
        LiveText {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            text: Format.percent(Sampler.cpu?.usage)
        }
        GraphSlot {
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            height: 16
            history: Sampler.cpuHistory
            count: 16
            ceiling: Format.ceiling(Sampler.cpuHistory.peak, 25, 100)
            lineColor: Theme.accent
            fillColor: Qt.alpha(Theme.accent, 0.16)
        }
        LiveText {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            bold: false
            chars: 2.8
            color: Theme.inkDim
            text: Format.degrees(Sampler.cpu?.temp)
        }
    }
}
