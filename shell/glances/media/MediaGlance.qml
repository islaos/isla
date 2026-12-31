// The Media glance: what plays in the pill, its art and wave in a bubble, the now playing card, transport actions.
import QtQuick
import qs.apps.spotify
import qs.glances.kit
import qs.services.state
import qs.panel.home.widgets
import qs.services.system
import qs.services.system.media.sources

// Shown while a player is active (Media: Spotify's own state when Spotify
// plays, else MPRIS). A click goes to where it plays; with several things
// playing it opens the card, which lists them.
GlanceDef {
    // Bound, not read on the click: it starts BrowserTabs' socket with the
    // shell, so the browser can connect before anything shows.
    readonly property bool several: MediaSources.several

    name: "media" // i18n: not text
    label: qsTrId("glances.mediaGlance.media")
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

    function activate(deck, entry) {
        if (several || !MediaSources.openCurrent())
            return false;
        deck.close("app"); // i18n: not text
        return true;
    }

    function activateBubble(deck, entry) {
        return activate(deck, entry);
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
                label: Media.playing ? qsTrId("glances.mediaGlance.pause") : qsTrId("glances.mediaGlance.play"),
                glyph: String.fromCodePoint(Media.playing ? 0xF03E4 : 0xF040A),
                keep: true,
                run: () => Media.togglePlaying()
            }
        ];
        if (Media.canGoNext)
            rows.push({
                label: qsTrId("glances.mediaGlance.next"),
                glyph: String.fromCodePoint(0xF04AD),
                hint: IslaState.showPlaying ? nextTitle() : "",
                run: () => Media.next()
            });
        if (Media.canLike)
            rows.push({
                label: Media.liked ? qsTrId("glances.mediaGlance.liked") : qsTrId("glances.mediaGlance.like"),
                glyph: String.fromCodePoint(Media.liked ? 0xF02D1 : 0xF02D5),
                on: Media.liked,
                keep: true,
                run: () => Media.toggleLike()
            });
        return rows.concat(viewActions());
    }

    function viewActions() {
        return [
            {
                label: qsTrId("glances.mediaGlance.openPlayer"),
                glyph: glyph,
                run: (deck, e) => e && e.side ? deck.bubbles.openCard(e.key) : deck.open(e)
            },
            {
                label: qsTrId("glances.mediaGlance.showWhatIsPlaying"),
                glyph: String.fromCodePoint(IslaState.showPlaying ? 0xF0208 : 0xF0209),
                on: IslaState.showPlaying,
                keep: true,
                run: () => IslaState.setIslandPref("showPlaying", !IslaState.showPlaying)
            }
        ];
    }
}
