// The Lyrics glance: the current synced lyric line in the pill and in a bubble, five lines in its card.
import QtQuick
import qs.glances.kit
import qs.services.state
import qs.services.system

// Shown while the song playing has synced lyrics (Spotify only: Media
// knows once Spotify polls, which the Media row, these rows and the
// cards hold while on screen). Its quick actions are the bubble ones.
GlanceDef {
    name: "lyrics" // i18n: not text
    label: qsTrId("glances.lyricsGlance.lyrics")
    glyph: Theme.glyph.formatQuoteOpen
    available: Media.lyricsAvailable
    row: Component {
        LyricsRow {}
    }
    mini: Component {
        LyricsMini {}
    }
    hub: Component {
        LyricsMini {
            onPurpose: true
        }
    }
    card: Component {
        LyricsCard {}
    }

    function menuHead(entry) {
        return {
            glyph: glyph,
            text: "",
            bold: IslaState.showPlaying ? Media.title : label,
            tail: IslaState.showPlaying && Media.artist ? ", " + Media.artist : ""
        };
    }
}
