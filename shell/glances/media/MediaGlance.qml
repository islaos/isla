// The Media glance: what plays in the pill, its art and wave in a bubble, the now playing card, transport actions.
import QtQuick
import qs.apps.spotify
import qs.glances.kit
import qs.services.state
import qs.panel.home.widgets
import qs.services.system

// Shown while a player is active (Media: Spotify's own state when Spotify
// plays, else MPRIS).
GlanceDef {
    name: "media" // i18n: not text
    label: qsTr("Media")
    glyph: String.fromCodePoint(0xF075A)
    available: Media.active
    row: Component {
        MediaRow {}
    }
    mini: Component {
        MediaMini {}
    }
    // The hub is opened on purpose: its tile keeps the art.
    hub: Component {
        MediaMini {
            onPurpose: true
        }
    }
    card: Component {
        NowPlayingCard {}
    }
    sizes: ["S", "Wide", "Large"] // i18n: not text
    wideColumns: 4
    widget: Component {
        MediaWidget {}
    }

    // Isla's own queue knows the next song; Spotify's does not reach here.
    function nextTitle() {
        const q = Media.fromSpotify ? Spotify.queuedByYou : [];
        return q && q.length > 0 ? q[0].title : "";
    }

    function menuHead(entry) {
        return {
            glyph: glyph,
            text: "",
            bold: IslaState.showPlaying ? Media.title : label,
            tail: IslaState.showPlaying && Media.artist ? ", " + Media.artist : ""
        };
    }

    function actions(entry) {
        const rows = [
            {
                label: Media.playing ? qsTr("Pause") : qsTr("Play"),
                glyph: String.fromCodePoint(Media.playing ? 0xF03E4 : 0xF040A),
                keep: true,
                run: () => Media.togglePlaying()
            }
        ];
        if (Media.canGoNext)
            rows.push({
                label: qsTr("Next"),
                glyph: String.fromCodePoint(0xF04AD),
                hint: IslaState.showPlaying ? nextTitle() : "",
                run: () => Media.next()
            });
        if (Media.canLike)
            rows.push({
                label: Media.liked ? qsTr("Liked") : qsTr("Like"),
                glyph: String.fromCodePoint(Media.liked ? 0xF02D1 : 0xF02D5),
                on: Media.liked,
                keep: true,
                run: () => Media.toggleLike()
            });
        rows.push({
            label: qsTr("Show what is playing"),
            glyph: String.fromCodePoint(IslaState.showPlaying ? 0xF0208 : 0xF0209),
            on: IslaState.showPlaying,
            keep: true,
            run: () => IslaState.setIslandPref("showPlaying", !IslaState.showPlaying)
        });
        return rows;
    }
}
