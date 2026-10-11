// The agents glance in the pill: the star in its disc and how many agents run and wait, Coral while one waits.
import QtQuick
import qs.glances.agents.live
import qs.glances.agents.parts
import qs.glances.kit
import qs.services.state

// 32 tall, padding 0 14 0 8, gap 8: the 20 px disc with the star
// (Laguna, Coral while one waits), the waiting count in Coral when any,
// then "N running" dim, or the summary when nothing runs.
GlanceRow {
    id: row

    readonly property bool waiting: Agents.counts.waiting > 0

    implicitWidth: 8 + line.implicitWidth + 14
    implicitHeight: 32

    Row {
        id: line

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            radius: 10
            color: row.waiting ? Theme.attentionTint : Theme.accentTint

            Spark {
                anchors.centerIn: parent
                size: 13
                color: row.waiting ? Theme.attention : Theme.accent
                active: Agents.counts.running > 0
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.waiting
            text: Agents.counts.waiting + " waiting"
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.attention
            renderType: Theme.textRendering
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.waiting || Agents.counts.running > 0
            text: row.waiting || Agents.counts.running > 0 ? Agents.counts.running + " running" : Agents.summary
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: row.waiting ? Font.Normal : Font.Bold
            font.features: { "tnum": 1 }
            color: row.waiting ? Theme.inkDim : Theme.ink
            renderType: Theme.textRendering
        }
    }
}
