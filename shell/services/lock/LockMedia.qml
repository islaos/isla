pragma Singleton

// What plays, for the lock screen: the MPRIS player that plays (else the first with a track), its title, artist and art, and its previous, play or pause and next.
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.services.state
import "../text/names.js" as Names

// The island's Media service also reads Spotify's Web API; the lock
// process keeps to MPRIS (spotifyd has it), which needs no sign-in. The
// lock shows the title and artist (HANDOFF "Slice 14"), nothing else of
// the player, and with "Show what is playing" off not even those: only the
// buttons are left. `fake` (dev hooks only) stands in for a player in the
// sandbox, which has none: {title, artist, playing}.
Singleton {
    id: root

    property var fake: null
    readonly property MprisPlayer player: {
        const all = Mpris.players.values;
        return all.find(p => p.isPlaying && p.trackTitle) ?? all.find(p => p.trackTitle) ?? null;
    }
    readonly property bool present: fake !== null || player !== null
    // Whether the lock says what plays, as the pill does.
    readonly property bool named: IslaState.showPlaying
    // A player names its own track: shown only cleaned (names.js), so no
    // bidi override, invisible or icon-font character reaches the lock.
    readonly property string title: clean(fake ? fake.title : player?.trackTitle ?? "")
    readonly property string artist: clean(fake ? fake.artist : player?.trackArtist ?? "")
    readonly property string art: fake || !named ? "" : player?.trackArtUrl ?? ""
    readonly property bool playing: fake ? fake.playing === true : player?.isPlaying ?? false
    readonly property bool canPrevious: fake !== null || (player?.canGoPrevious ?? false)
    readonly property bool canNext: fake !== null || (player?.canGoNext ?? false)

    function clean(raw) {
        return raw && named ? Names.safe(raw, "") : "";
    }

    function previous() {
        if (player?.canGoPrevious)
            player.previous();
    }

    function toggle() {
        if (fake)
            fake = Object.assign({}, fake, {
                playing: !fake.playing
            });
        else if (player?.canTogglePlaying)
            player.togglePlaying();
    }

    function next() {
        if (player?.canGoNext)
            player.next();
    }
}
