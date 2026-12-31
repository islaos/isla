pragma ComponentBehavior: Bound

// Lyrics presentation (Ctrl+Y): the header, the following lines and the loading, empty and error states.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui
import qs.apps.spotify.lyrics.lines

// SpotifyView sizes it 580 x 388 (the island is 458 with its mini player),
// toggles `shown`, routes keys through handleKey() first and listens to
// back(). States follow Spotify.lyrics.state: word and synced lines, plain
// text, instrumental, missing and offline (with Try again), unavailable
// (Isla.Playback did not load), loading (line-shaped bones) and none
// (episodes).
Item {
    id: lyricsView

    property bool shown: false
    readonly property string lyricsState: Spotify.lyrics.state
    readonly property bool hasLines: lyricsState === "word" || lyricsState === "synced" || lyricsState === "plain"

    signal back

    // Opening the view: follow again and stand on the current line at once
    // (no scroll-in from a stale place), once the rows have laid out.
    onShownChanged: {
        if (shown)
            Qt.callLater(() => {
                lines.setFollow(true);
                lines.place();
            });
    }

    // Keys while the lyrics are on screen; true when handled. Alt+[ and
    // Alt+] work in the search field too; the rest only outside it.
    function handleKey(event, inField) {
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        if (alt && (event.key === Qt.Key_BracketLeft || event.key === Qt.Key_BracketRight)) {
            Spotify.nudgeLyrics(event.key === Qt.Key_BracketRight ? 250 : -250);
            return true;
        }
        if (inField || (event.modifiers & (Qt.ControlModifier | Qt.AltModifier)) !== 0)
            return false;
        return handlePlainKey(event.key);
    }

    // F follows, Up/Down pick a line, Enter seeks to it (or retries).
    function handlePlainKey(key) {
        if (key === Qt.Key_F) {
            lines.setFollow(true);
            return true;
        }
        if ((key === Qt.Key_Up || key === Qt.Key_Down) && hasLines && lyricsState !== "plain") {
            lines.moveFocus(key === Qt.Key_Down ? 1 : -1);
            return true;
        }
        if (key !== Qt.Key_Return && key !== Qt.Key_Enter)
            return false;
        if (lines.seekFocused())
            return true;
        if (lyricsState !== "missing" && lyricsState !== "offline")
            return false;
        Spotify.retryLyrics();
        return true;
    }

    implicitWidth: 580
    implicitHeight: 388

    Reveal {
        shown: lyricsView.shown
        delay: 60
        width: parent.width
        height: header.implicitHeight
        fromScale: 0.97

        LyricsHeader {
            id: header

            anchors.fill: parent
            onBack: lyricsView.back()
        }
    }

    Reveal {
        y: 68
        width: parent.width
        height: 312
        shown: lyricsView.shown
        delay: 100
        fromScale: 0.98

        LyricLines {
            id: lines

            anchors.fill: parent
            visible: lyricsView.hasLines
        }

        // Loading: six line-shaped bones.
        Column {
            x: 30
            y: 48
            spacing: 18
            visible: lyricsView.lyricsState === "loading"

            Repeater {
                model: [380, 300, 420, 260, 340, 220]

                delegate: Bone {
                    required property int modelData

                    width: modelData
                    height: 18
                    radius: 9
                }
            }
        }

        EmptyState {
            anchors.fill: parent
            // The mock pads lyrics' empty state 20 at the bottom (10 more than lists).
            anchors.bottomMargin: 10
            visible: copy !== null
            readonly property var copy: ({
                    instrumental: {
                        glyph: Icons.note,
                        title: qsTrId("spotify.lyricsView.instrumental"),
                        text: qsTrId("spotify.lyricsView.thisTrackHasNoWords"),
                        action: "",
                        primary: false
                    },
                    missing: {
                        glyph: Icons.lyricsMissing,
                        title: qsTrId("spotify.lyricsView.noLyricsForThisSong"),
                        text: qsTrId("spotify.lyricsView.lrclibDoesntHaveThemYet"),
                        action: qsTrId("spotify.lyricsView.tryAgain"),
                        primary: false
                    },
                    offline: {
                        glyph: Icons.lyricsOffline,
                        title: qsTrId("spotify.lyricsView.cantReachLrclib"),
                        text: qsTrId("spotify.lyricsView.lyricsComeBackWhenThe"),
                        action: qsTrId("spotify.lyricsView.tryAgain"),
                        primary: true
                    },
                    unavailable: {
                        glyph: Icons.lyricsMissing,
                        title: qsTrId("spotify.lyricsView.lyricsAreUnavailable"),
                        text: qsTrId("spotify.lyricsView.islasPlaybackModuleDidntLoad"),
                        action: "",
                        primary: false
                    },
                    none: {
                        glyph: Icons.lyricsEpisode,
                        title: qsTrId("spotify.lyricsView.episodesHaveNoLyrics"),
                        text: qsTrId("spotify.lyricsView.lyricsComeBackWithThe"),
                        action: "",
                        primary: false
                    }
                })[lyricsView.lyricsState === "none" && !Spotify.track ? "" : lyricsView.lyricsState] || null
            glyph: copy ? copy.glyph : ""
            title: copy ? copy.title : ""
            text: copy ? copy.text : ""
            actionText: copy ? copy.action : ""
            actionPrimary: copy ? copy.primary : true
            onAction: Spotify.retryLyrics()
        }
    }
}
