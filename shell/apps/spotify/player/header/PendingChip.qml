// Rate limited: how many commands wait out Spotify's backoff, at the right end of the device row.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// 24 tall, right aligned by the parent: an hourglass glyph 12 and
// "N changes waiting" 400 12/16, both ink faint, 5 apart.
Row {
    readonly property int count: Spotify.pendingChanges

    height: 24
    spacing: 5
    Accessible.role: Accessible.StaticText
    Accessible.name: label.text

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 12
        color: Theme.inkFaint
        text: Icons.timerSand
    }
    Text {
        id: label

        anchors.verticalCenter: parent.verticalCenter
        text: parent.count === 1 ? "1 change waiting" : parent.count + " changes waiting"
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
