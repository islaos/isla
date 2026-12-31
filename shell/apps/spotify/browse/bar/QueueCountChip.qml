// The queue count chip shown for 2 s after Shift Enter during a search.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.ui
import qs.services.state

Rectangle {
    id: chip

    property bool shown: false
    property int count: 0

    function bump() {
        bumpAnim.restart();
    }

    anchors.right: parent.right
    anchors.rightMargin: 14
    y: 3
    width: countRow.implicitWidth + 20
    height: 28
    radius: 14
    color: Theme.accentTint
    opacity: shown ? 1 : 0
    transform: Translate {
        y: chip.shown ? 0 : 4

        Behavior on y {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Row {
        id: countRow

        x: 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            color: Theme.accent
            text: Icons.queue
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTrId("spotify.queueCountChip.queue")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.accent
            renderType: Theme.textRendering
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: String(chip.count)
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: Theme.accent
            renderType: Theme.textRendering

            NumberAnimation on scale {
                id: bumpAnim

                running: false
                from: 1.35
                to: 1
                duration: 360
                easing.type: Easing.OutBack
            }
        }
    }
}
