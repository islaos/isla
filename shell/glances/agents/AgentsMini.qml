// The agents glance in a bubble: the star and the running count, Coral with the waiting count while one waits.
import QtQuick
import qs.glances.agents.live
import qs.glances.agents.parts
import qs.services.state

// 32 tall (a bubble's mini), padding 0 10.
Item {
    id: mini

    readonly property bool waiting: Agents.counts.waiting > 0

    implicitWidth: line.implicitWidth + 20
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 6

        Spark {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            color: mini.waiting ? Theme.attention : Theme.accent
            active: Agents.counts.running > 0
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: mini.waiting ? Agents.counts.waiting : Agents.counts.running
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            color: mini.waiting ? Theme.attention : Theme.ink
            renderType: Theme.textRendering
        }
    }
}
