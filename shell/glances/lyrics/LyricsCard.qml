// The Letra card: the song on top, then five synced lines around the current one, scrolling with the song.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.glances.parts
import qs.services.system

// Mock x_lyrics (420 x 236, r34): head with art 40, "<artist>, letra
// sincronizada", then LyricScroll.
CardBody {
    id: card

    ActiveHold {
        when: card.shown && Spotify.ready
    }

    Section {
        shown: card.shown
        delay: 60

        CardHead {
            useArt: true
            art: Media.art
            title: Media.title
            sub: (Media.artist ? Media.artist + ", " : "") + "letra sincronizada"
            onFold: card.closeRequested()
        }
    }

    Section {
        shown: card.shown
        delay: 100

        LyricScroll {}
    }
}
