// The track number (or the playing equalizer) at the left of a numbered row.
import QtQuick
import qs.apps.spotify.kit
import qs.ui
import qs.services.state

Item {
    id: root

    property var row: ({})
    property bool playing: false
    property bool paused: false
    property bool lit: false

    x: 8
    y: 4
    width: 40
    height: 40
    visible: row.num !== undefined

    Text {
        anchors.centerIn: parent
        visible: !root.playing
        text: root.row.num !== undefined ? String(root.row.num) : ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: root.lit ? Theme.inkDim : Theme.inkFaint
        renderType: Theme.textRendering
    }
    Bars {
        anchors.centerIn: parent
        visible: root.playing
        playing: !root.paused
    }
}
