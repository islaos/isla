// The Media card: "Now playing", the now playing box (art, titles, transport, progress) and the foot (shuffle, repeat, like, up next).
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.glances.media.box
import qs.glances.parts
import qs.services.state
import qs.services.system
import qs.services.system.media.sources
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
        return where === "" ? qsTrId("glances.nowPlayingCard.nothingPlaying") : Media.playing ? where : qsTrId("glances.nowPlayingCard.paused").arg(where);
    }

    // Gone to where it plays: the island gets out of the way.
    function leave() {
        if (inBubble)
            deck.bubbles.closeCard();
        else
            deck.close("app"); // i18n: not text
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
            title: qsTrId("glances.nowPlayingCard.nowPlaying")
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
            onOpened: if (MediaSources.openCurrent())
                card.leave()
        }
    }

    SourceGroup {
        shown: card.shown
        delay: 120
        visible: MediaSources.several
        onOpened: card.leave()
    }

    Section {
        shown: card.shown
        delay: 140

        MediaFoot {
            upNext: card.upNext
        }
    }
}
