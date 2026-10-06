// Player header text: the title with its like toggle, the artist and album line, and the device chip or a notice.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state

// 452 x 76 at x 108 next to the cover: title row 24 (title 700 18/24, the
// 28 px like right after it), artist row 18 two below (artist, then the
// album in faint after a dot; for episodes the show and its publisher),
// the device chip 8 below. Nothing playing: dim title and a hint, no like,
// no chip. Connecting: two skeleton bars.
Item {
    id: header

    property bool drawerOpen: false
    property bool showKeys: false
    readonly property var track: Spotify.track
    readonly property bool connecting: !Spotify.stateKnown
    readonly property bool idle: track === null && Spotify.stateKnown
    readonly property alias like: likeButton
    readonly property alias chip: deviceChip
    // Offline keeps the last known state, dimmed.
    readonly property bool offline: !Spotify.online && !connecting
    readonly property real dimmed: offline ? 0.5 : 1
    readonly property string albumText: track ? (track.kind === "episode" ? track.publisher : track.album) : ""

    signal openDevices
    signal openArtist

    implicitWidth: 452
    implicitHeight: 76

    component Line: Text {
        elide: Text.ElideRight
        font.family: Theme.font
        renderType: Theme.textRendering
        maximumLineCount: 1
    }

    Line {
        id: title

        visible: !header.connecting
        opacity: header.dimmed
        width: Math.min(implicitWidth, header.width - 34)
        height: 24
        verticalAlignment: Text.AlignVCenter
        text: header.track ? header.track.title : "Nothing playing"
        font.pixelSize: Theme.fs(18)
        font.weight: Font.Bold
        font.letterSpacing: -0.09
        color: header.track ? Theme.ink : Theme.inkDim
    }

    LikeButton {
        id: likeButton

        x: title.width + 6
        y: -2
        visible: header.track !== null
        opacity: header.dimmed
    }

    Row {
        y: 26
        width: header.width
        height: 18
        spacing: 6
        visible: !header.connecting
        opacity: header.dimmed

        Line {
            id: artist

            width: Math.min(implicitWidth, header.width - (album.visible ? Math.min(album.implicitWidth + 12, header.width * 0.45) : 0))
            height: 18
            verticalAlignment: Text.AlignVCenter
            text: header.track ? header.track.artists : "Spotify has nothing loaded"
            font.pixelSize: Theme.fs(14)
            font.underline: artistMouse.containsMouse
            color: artistMouse.containsMouse ? Theme.ink : Theme.inkDim

            MouseArea {
                id: artistMouse

                anchors.fill: parent
                enabled: header.track !== null && header.track.artistUri !== ""
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: header.openArtist()
            }
        }
        Line {
            visible: album.visible
            height: 18
            verticalAlignment: Text.AlignVCenter
            text: "\u00b7"
            font.pixelSize: Theme.fs(14)
            color: Theme.inkFaint
        }
        Line {
            id: album

            visible: header.albumText !== ""
            width: Math.min(implicitWidth, header.width - artist.width - 22)
            height: 18
            verticalAlignment: Text.AlignVCenter
            text: header.albumText
            font.pixelSize: Theme.fs(14)
            color: Theme.inkFaint
        }
    }

    DeviceChip {
        id: deviceChip

        y: 52
        visible: !header.connecting && !header.offline && (!header.idle || Spotify.notice !== "")
        // Free account: the premium card already says what the 403 notice would.
        quietNotice: !Spotify.premium && Spotify.noticeGlyph === Icons.crown
        open: header.drawerOpen
        showKeys: header.showKeys
        onClicked: header.openDevices()
    }

    // Offline: why and when, in the chip's place.
    OfflineRow {
        y: 52
        visible: header.offline
    }

    // Rate limited: the commands waiting out the backoff, at the row's right end.
    PendingChip {
        x: header.width - width
        y: 52
        visible: Spotify.pendingChanges > 0 && !header.offline
    }

    // Connecting: the shapes of the two lines while the first state is on its way.
    Bone {
        y: 9
        width: 180
        height: 12
        visible: header.connecting
    }
    Bone {
        y: 28
        width: 120
        height: 12
        visible: header.connecting
    }
}
