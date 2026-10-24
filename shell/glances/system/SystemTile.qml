// The System glance on Home's hub tile: CPU busy share, a 40 x 14 line of its last samples over the accent at 16%, and the temperature, 13 bold.
import QtQuick
import qs.glances.system.parts
import qs.services.sampler
import qs.services.state
import "format.js" as Format

// HANDOFF slice 6, hub tile: under the tile's "System". From the left
// like the hub's other tiles (6 in, where the tile's label starts), the
// percentage left aligned in a 3.6 ch box ("100%" fits): a right aligned
// "13%" would float off the label. Samples every 2 s while the panel
// shows it.
Item {
    id: mini

    implicitWidth: line.implicitWidth + 6
    implicitHeight: 32

    SamplerWatch {
        active: mini.visible
        kinds: ["cpu"]
        interval: 2000
    }

    Row {
        id: line

        anchors.verticalCenter: parent.verticalCenter
        x: 6
        spacing: 4

        LiveText {
            anchors.verticalCenter: parent.verticalCenter
            chars: 3.6
            align: Text.AlignLeft
            text: Format.percent(Sampler.cpu?.usage)
        }
        GraphSlot {
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 14
            history: Sampler.cpuHistory
            count: 16
            ceiling: Format.ceiling(Sampler.cpuHistory.peak, 25, 100)
            lineColor: Theme.accent
            fillColor: Qt.alpha(Theme.accent, 0.16)
        }
        LiveText {
            anchors.verticalCenter: parent.verticalCenter
            chars: 2.8
            text: Format.degrees(Sampler.cpu?.temp)
        }
    }
}
