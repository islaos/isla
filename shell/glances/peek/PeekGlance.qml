// The track peek: a new song as a 3 s temporary row; a click opens the media card, right click the player's quick actions.
import QtQuick
import qs.glances.kit
import qs.services.state
import qs.services.system

// TempState.peek() pushes { key: "peek", id: "peek", kind: "temp", data }
// on a track change (Media.announce: a new song, a media key) while
// IslaState.trackPeek is on. Never an ear, never kept in Pending.
GlanceDef {
    name: "peek" // i18n: not text
    label: qsTrId("glances.peekGlance.track")
    glyph: Theme.glyph.music
    bubbleable: false
    hideable: false
    row: Component {
        PeekRow {}
    }

    function menuHead(entry) {
        return {
            glyph: glyph,
            text: "",
            bold: Media.title,
            tail: Media.artist ? ", " + Media.artist : ""
        };
    }

    function actions(entry) {
        const rows = [
            {
                label: Media.playing ? qsTrId("glances.peekGlance.pause") : qsTrId("glances.peekGlance.play"),
                glyph: Media.playing ? Theme.glyph.pause : Theme.glyph.play,
                keep: true,
                run: () => Media.togglePlaying()
            },
            {
                label: qsTrId("glances.peekGlance.next"),
                glyph: Theme.glyph.next,
                run: () => Media.next()
            }
        ];
        if (Media.canLike)
            rows.push({
                label: Media.liked ? qsTrId("glances.peekGlance.liked") : qsTrId("glances.peekGlance.like"),
                glyph: String.fromCodePoint(Media.liked ? 0xF02D1 : 0xF02D5),
                on: Media.liked,
                keep: true,
                run: () => Media.toggleLike()
            });
        return rows;
    }

    // Opens the Media glance's card when there is one.
    function activate(deck, entry) {
        const media = {
            key: "media",
            id: "media",
            kind: "glance",
            data: null
        };
        const def = deck.defOf(media);
        if (def && def.card)
            deck.temps.open(entry.key, "glance", media);
        return true;
    }
}
