// Offline: the device chip's slot says Spotify can't be reached and counts down to the next attempt.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// 24 tall: wifi-off glyph 13 and "Can't reach Spotify" 12 in danger, a
// faint dot, then "Retrying in N s" (tabular, faint) counting down to
// Spotify.retryAt. Ticks once a second, only while shown.
Row {
    id: row

    property real now: Date.now()
    readonly property int secondsLeft: Math.max(0, Math.ceil((Spotify.retryAt - now) / 1000))

    height: 24
    spacing: 6
    Accessible.role: Accessible.StaticText
    Accessible.name: qsTrId("spotify.offlineRow.cantReachSpotify").arg(retry.text)

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: row.visible
        onTriggered: row.now = Date.now()
    }

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        color: Theme.danger
        text: Icons.wifiOff
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("spotify.offlineRow.cantReachSpotify2")
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.danger
        renderType: Theme.textRendering
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 7
        height: 3
        color: "transparent"

        Rectangle {
            x: 2
            width: 3
            height: 3
            radius: 1.5
            color: Theme.inkFaint
        }
    }
    Text {
        id: retry

        anchors.verticalCenter: parent.verticalCenter
        text: row.secondsLeft > 0 ? qsTrId("spotify.offlineRow.retryingInS").arg(row.secondsLeft) : qsTrId("spotify.offlineRow.retryingNow")
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
