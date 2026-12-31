pragma ComponentBehavior: Bound

// The system widget's Large form: a bar each for CPU, memory, GPU and disk, over uptime and network rates.
import QtQuick
import qs.glances.parts
import qs.services.sampler
import qs.services.state
import "../format.js" as Format
import "meters.js" as Meters
import "../../../services/i18n/fill.js" as Fill

Item {
    id: large

    readonly property var meters: Meters.list(Sampler, Format)
    readonly property string foot: Sampler.load ? Fill.fill(qsTrId("glances.systemMeters.networkDownUp"), [Format.uptime(Sampler.load.uptime), Format.rate(Sampler.network?.rx), Format.rate(Sampler.network?.tx)]) : ""

    Column {
        x: 14
        y: 12
        width: parent.width - 28
        spacing: 8

        Repeater {
            model: large.meters.length

            delegate: MeterRow {
                required property int index

                width: parent.width
                meter: large.meters[index]
            }
        }
    }

    Label {
        x: 14
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        width: parent.width - 28
        elide: Text.ElideRight
        size: 11
        color: Theme.inkDim
        text: large.foot
    }
}
