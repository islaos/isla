// Header inside an album, artist, playlist or show page: a back button, the title and the kind.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse.results
import qs.services.state
import "../service/rows/words.js" as Words

// Takes the tab bar's place (crossfading, 160 ms) while a page is drilled in.
Row {
    id: header

    property string title
    property string kind
    property bool active: false

    signal backClicked

    spacing: 8
    opacity: active ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    IconButton {
        anchors.verticalCenter: parent.verticalCenter
        label: qsTrId("spotify.drillHeader.back")
        glyph: Icons.back
        onClicked: header.backClicked()
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: header.title
        width: Math.min(implicitWidth, 360)
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Words.kind(header.kind)
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
