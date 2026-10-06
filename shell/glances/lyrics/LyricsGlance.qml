// The Lyrics glance: the current synced lyric line in the pill and in a bubble, five lines in its card.
import QtQuick
import qs.glances.kit
import qs.services.system

// Shown while the song playing has synced lyrics (Spotify only: Media
// knows once Spotify polls, which the Media row, these rows and the
// cards hold while on screen). Its quick actions are the bubble ones.
GlanceDef {
    name: "lyrics"
    label: "Lyrics"
    glyph: String.fromCodePoint(0xF036C)
    available: Media.lyricsAvailable
    row: Component {
        LyricsRow {}
    }
    mini: Component {
        LyricsMini {}
    }
    card: Component {
        LyricsCard {}
    }

    function menuHead(entry) {
        return { glyph: glyph, text: "", bold: Media.title, tail: Media.artist ? ", " + Media.artist : "" };
    }
}
