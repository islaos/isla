// The notice in the device chip's slot: info dim, ok with an accent glyph, error in danger.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

Row {
    id: notice

    property bool shown: false

    anchors.verticalCenter: parent.verticalCenter
    spacing: 6
    opacity: notice.shown ? 1 : 0
    visible: opacity > 0.01
    transform: Translate {
        y: notice.shown ? 0 : 6

        Behavior on y {
            NumberAnimation {
                duration: 240
                easing.type: Easing.OutCubic
            }
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 200
        }
    }

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        visible: text !== ""
        // Rate limited: the info glyph (the hourglass) in accent.
        color: Spotify.noticeKind === "error" ? Theme.danger : Spotify.noticeKind === "ok" || Spotify.rateLimited ? Theme.accent : Theme.inkDim
        text: Spotify.noticeGlyph !== "" ? Spotify.noticeGlyph : Spotify.noticeKind === "error" ? Icons.alert : ""
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Spotify.notice
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Spotify.noticeKind === "error" ? Theme.danger : Theme.inkDim
        renderType: Theme.textRendering
    }
}
