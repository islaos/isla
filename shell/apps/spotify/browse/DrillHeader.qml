// Header inside an album, artist or playlist: a back button, the title and the kind.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

Row {
    id: header

    // The drilled-in page ({ title, kind }), or null.
    property var page: null
    property bool active: false

    signal backClicked

    spacing: 6
    opacity: active ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    CircleButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 28
        quiet: true
        label: "Back"
        glyph: Icons.back
        onClicked: header.backClicked()
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: header.page ? header.page.title : ""
        width: Math.min(implicitWidth, 360)
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: 14
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Text.NativeRendering
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: !header.page ? "" : header.page.kind === "album" ? "Album" : header.page.kind === "artist" ? "Artist" : header.page.kind === "playlist" ? "Playlist" : ""
        font.family: Theme.font
        font.pixelSize: 12
        color: Theme.inkDim
        renderType: Text.NativeRendering
    }
}
