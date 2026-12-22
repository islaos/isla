// The Media card: "Now playing", the now playing box (art, titles, transport, progress) and the foot (shuffle, repeat, like, up next).
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.glances.parts
import qs.services.state
import qs.services.system
import qs.ui

// Mock x_media (420 x 240, r34). Spotify polls while the card is shown;
// an MPRIS position is read every 250 ms then.
CardBody {
    id: card

    property real mprisPosition: 0
    readonly property real position: Media.fromSpotify ? Media.spotifyPosition : mprisPosition
    readonly property string upNext: nextTitle()

    function nextTitle() {
        const q = Media.fromSpotify ? Spotify.queuedByYou : [];
        return q && q.length > 0 ? q[0].title : "";
    }

    function source() {
        const where = Media.fromSpotify ? "Spotify" + (Media.deviceName ? ", " + Media.deviceName : "") : Media.playerName; // i18n: not text
        return where === "" ? qsTr("Nothing playing") : Media.playing ? where : qsTr("%1, paused").arg(where);
    }

    ActiveHold {
        when: card.shown && Spotify.ready
    }

    Timer {
        interval: 250
        repeat: true
        triggeredOnStart: true
        running: card.shown && Media.active && !Media.fromSpotify
        onTriggered: card.mprisPosition = Media.mprisPosition()
    }

    Section {
        shown: card.shown
        delay: 60

        CardHead {
            glyph: String.fromCodePoint(0xF075A)
            title: qsTr("Now playing")
            sub: card.source()
            back: card.fromPanel
            onFold: card.closeRequested()
        }
    }

    Section {
        shown: card.shown
        delay: 100

        MediaBox {
            position: card.position
            onSought: seconds => card.mprisPosition = seconds
        }
    }

    Section {
        shown: card.shown
        delay: 140

        Foot {
            note: card.upNext !== "" ? qsTr("Up next: %1").arg(card.upNext) : ""

            FootIcon {
                on: Spotify.shuffle
                text: String.fromCodePoint(0xF049D)
                label: qsTr("Shuffle")
                visible: Media.fromSpotify
                onClicked: Spotify.toggleShuffle()
            }
            FootIcon {
                on: Spotify.repeat !== "off"
                text: String.fromCodePoint(Spotify.repeat === "track" ? 0xF0458 : 0xF0456)
                label: qsTr("Repeat")
                visible: Media.fromSpotify
                onClicked: Spotify.cycleRepeat()
            }
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                width: 30
                bare: true
                on: Media.liked
                glyph: String.fromCodePoint(Media.liked ? 0xF02D1 : 0xF02D5)
                label: Media.liked ? qsTr("Liked") : qsTr("Like")
                visible: Media.canLike
                onClicked: Media.toggleLike()
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                size: 13
                color: Theme.inkDim
                text: Media.isMusic ? "" : Media.playerName
                visible: !Media.fromSpotify && text !== ""
            }
        }
    }

    // Mock .x-foot-icons: a bare 16 px glyph in ink dim (accent when on).
    component FootIcon: Glyph {
        id: icon

        property bool on: false
        property string label

        signal clicked

        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        size: 16
        color: on ? Theme.accent : iconMouse.containsMouse ? Theme.ink : Theme.inkDim

        Accessible.role: Accessible.Button
        Accessible.name: label

        MouseArea {
            id: iconMouse

            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: icon.clicked()
        }
    }
}
