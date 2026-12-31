// Player volume: the mute toggle glyph and an 88 px live scrubber with a percent tooltip; dim when the device has a fixed volume.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.view.hints
import qs.apps.spotify.player.scrub

// Mute (32) + 4 + scrubber (88). The glyph follows the level and mutes on
// click (Spotify.toggleMute remembers the level). The wheel steps 5%. On a
// device without volume the whole control dims to 40% and says why on hover.
Item {
    id: volume

    property bool showKeys: false
    readonly property bool canChange: Spotify.device !== null && Spotify.device.supportsVolume
    readonly property alias mute: muteButton
    readonly property alias bar: bar

    implicitWidth: 124
    implicitHeight: 32

    Item {
        anchors.fill: parent
        opacity: volume.canChange ? 1 : 0.4

        KeyButton {
            id: muteButton

            anchors.verticalCenter: parent.verticalCenter
            diameter: 32
            dim: true
            checkable: true
            label: Spotify.muted ? qsTrId("spotify.volumeControl.unmute") : qsTrId("spotify.volumeControl.mute")
            glyph: Spotify.muted || Spotify.volume <= 0 ? Icons.volumeOff : Spotify.volume < 34 ? Icons.volumeLow : Spotify.volume < 67 ? Icons.volumeMedium : Icons.volumeHigh
            keyHint: "Ctrl M" // i18n: not text
            showKeys: volume.showKeys
            Accessible.checked: Spotify.muted
            onClicked: Spotify.toggleMute()
        }

        Scrubber {
            id: bar

            x: 36
            width: 88
            anchors.verticalCenter: parent.verticalCenter
            live: true
            label: qsTrId("spotify.volumeControl.spotifyVolume")
            enabledInput: volume.canChange
            value: Spotify.muted ? 0 : Spotify.volume / 100
            spokenValue: (Spotify.muted ? 0 : Spotify.volume) + "%"
            onMoved: v => Spotify.setVolume(Math.round(v * 100))

            KeyTip {
                side: "tucked"
                y: 26
                text: "Ctrl \u2191\u2193" // i18n: not text
                shown: volume.showKeys
            }
        }
    }

    // The fixed-volume reason, over the dimmed control.
    MouseArea {
        id: fixedHover

        anchors.fill: parent
        visible: !volume.canChange
        hoverEnabled: true
    }

    Tooltip {
        y: -24
        // Kept inside the island's right edge.
        anchorX: volume.width - width / 2
        shown: fixedHover.containsMouse
        text: qsTrId("spotify.volumeControl.thisDeviceHasAFixed")
    }
}
