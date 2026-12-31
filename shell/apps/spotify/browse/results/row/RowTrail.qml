// The right end of a browser row: the meta (or what Enter does), the queued check, remove and open buttons.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui
import qs.apps.spotify.browse.results
import "../../../service/rows/words.js" as Words

// The meta crossfades (140 ms) to the Enter hint while `showHint`. A row
// queued in Isla's list shows a check in place of its meta. The remove
// button (Isla's queued rows) shows on hover or selection; the chevron
// opens albums, artists, playlists and shows.
Row {
    id: trail

    property var row: ({})
    property bool showHint: false
    property bool queued: false
    property bool removable: false
    property bool openable: false
    property bool selected: false
    property bool revealed: false
    // On the keyboard's selected row: text one level up.
    property bool lit: false

    signal opened
    signal removed

    spacing: 4

    Item {
        id: metaSlot

        width: trail.queued ? queuedGlyph.width : metaText.implicitWidth
        height: trail.height

        Text {
            id: metaText

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: !trail.queued
            // i18n: not text
            text: Words.of(trail.row, "meta")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: trail.lit ? Theme.inkDim : Theme.inkFaint
            opacity: trail.showHint ? 0 : 1
            renderType: Theme.textRendering

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }
        }

        Glyph {
            id: queuedGlyph

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: trail.queued
            size: 15
            color: Theme.accent
            text: Icons.queued
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            opacity: trail.showHint && !trail.queued ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                // i18n: not text
                text: Words.of(trail.row, "action") || (trail.row.play ? qsTrId("spotify.rowTrail.play") : qsTrId("spotify.rowTrail.open"))
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: trail.lit ? Theme.ink : Theme.inkDim
                renderType: Theme.textRendering
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 13
                color: trail.lit ? Theme.ink : Theme.inkDim
                text: Icons.enter
            }
        }
    }

    IconButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: trail.removable
        glyphSize: 15
        glyph: Icons.close
        label: qsTrId("spotify.rowTrail.removeFromTheQueue")
        opacity: trail.revealed ? 1 : 0
        onClicked: trail.removed()

        Behavior on opacity {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
    }

    IconButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: trail.openable
        glyph: Icons.open
        // i18n: not text
        label: qsTrId("spotify.rowTrail.open2").arg(Words.of(trail.row, "title"))
        restColor: trail.lit ? Theme.inkDim : Theme.inkFaint
        emphasized: trail.selected
        onClicked: trail.opened()
    }
}
