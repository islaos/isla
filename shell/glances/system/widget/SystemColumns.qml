pragma ComponentBehavior: Bound

// The system widget's Wide form: three numbers side by side.
import QtQuick
import qs.glances.parts
import qs.services.sampler
import qs.services.state
import "../format.js" as Format

Row {
    id: columns

    readonly property var values: [["CPU", Format.percent(Sampler.cpu?.usage)], ["RAM", Format.size(Sampler.memory?.used)], Sampler.gpu ? ["GPU", Format.degrees(Sampler.gpuNow?.temp)] : [qsTrId("glances.systemColumns.temp"), Format.degrees(Sampler.cpu?.temp)]] // i18n: not text

    x: 12
    width: parent ? parent.width - 24 : 0
    height: parent ? parent.height : 0

    Repeater {
        model: 3

        delegate: Column {
            id: column

            required property int index

            y: Math.round((columns.height - height) / 2)
            width: columns.width / 3

            Label {
                size: 11
                color: Theme.inkDim
                text: columns.values[column.index][0]
            }

            Label {
                size: 15
                bold: true
                tnum: true
                text: columns.values[column.index][1]
            }
        }
    }
}
