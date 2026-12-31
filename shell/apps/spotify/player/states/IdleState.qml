// Nothing playing: the mock's quiet empty state, pointing at the two ways in (Liked Songs and search).
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// Centred in the card: a 48 round note, "Nothing playing", one line of
// help and two small pills, 10 apart (the mock's Idle.jsx).
Reveal {
    id: idle

    signal search

    delay: 60
    fromScale: 0.98

    function playLiked() {
        Spotify.load("liked", null, page => {
            const hero = page && !page.error && page.rows.length > 0 ? page.rows[0] : null;
            if (hero && hero.play)
                Spotify.play(hero.play);
        });
    }

    component Pill: Rectangle {
        id: pill

        property string text
        property string glyph
        property bool accent: false
        signal clicked

        implicitWidth: row.implicitWidth + 24
        implicitHeight: 28
        radius: 14
        color: accent ? (area.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent) : (area.containsMouse ? Theme.fillHover : Theme.fill)
        scale: area.pressed ? 0.96 : 1
        Accessible.role: Accessible.Button
        Accessible.name: text

        Behavior on scale {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: row

            anchors.centerIn: parent
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                text: pill.glyph
                color: pill.accent ? Theme.inkOnAccent : Theme.ink
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: pill.text
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.DemiBold
                color: pill.accent ? Theme.inkOnAccent : Theme.ink
                renderType: Theme.textRendering
            }
        }
        MouseArea {
            id: area

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 10

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 48
            height: 48
            radius: 24
            color: Theme.fill

            Glyph {
                anchors.centerIn: parent
                size: 22
                text: Icons.note
                color: Theme.inkDim
            }
        }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTrId("spotify.idleState.nothingPlaying")
                font.family: Theme.font
                font.pixelSize: Theme.fs(16)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTrId("spotify.idleState.startSomethingHereOrFrom")
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Pill {
                accent: true
                glyph: Icons.heartOutline
                text: qsTrId("spotify.idleState.playLikedSongs")
                onClicked: idle.playLiked()
            }
            Pill {
                glyph: Icons.search
                text: qsTrId("spotify.idleState.search")
                onClicked: idle.search()
            }
        }
    }
}
