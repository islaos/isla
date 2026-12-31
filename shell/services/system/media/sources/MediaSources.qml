pragma Singleton

// Everything that plays now, and going to where it plays: the browser tab, the app's window or the island's own app.
import QtQuick
import Quickshell
import qs.apps.ytmusic
import qs.services.demo
import qs.services.state
import qs.services.system
import "sources.js" as Sources

// Media answers "what plays" with one player; this lists them all. Without
// the Isla Tabs extension a browser counts as one source, and going there
// raises its window but cannot pick the tab.
Singleton {
    id: root

    readonly property var playing: Sources.playing(Media.players, BrowserTabs.tabs, kindOf)
    // More than one thing plays, so a click has to ask which.
    readonly property bool several: playing.length > 1

    function kindOf(player) {
        if (YouTubeMusic.owns(player))
            return "ytmusic"; // i18n: not text
        return /spotif/i.test([player.identity, player.desktopEntry, player.dbusName].join(" ")) ? "spotify" : "player"; // i18n: not text
    }

    function titleOf(source) {
        return Demo.hidesMusic ? qsTrId("system.mediaSources.nowPlaying") : source.title;
    }

    // Goes to what the island shows as playing; false when it is nowhere.
    function openCurrent() {
        if (Media.fromSpotify && IslaState.spotifyEnabled) {
            IslaState.openSpotify();
            return true;
        }
        const source = Sources.current(Media.player, BrowserTabs.tabs, kindOf);
        return source !== null && open(source);
    }

    function open(source) {
        if (source.kind === "tab") {
            answer.tab = source.tab;
            answer.restart();
            BrowserTabs.focus(source.tab);
            return true;
        }
        if (source.kind === "ytmusic") {
            IslaState.openWebApp("ytmusic");
            return true;
        }
        if (source.kind === "spotify" && IslaState.spotifyEnabled) {
            IslaState.openSpotify();
            return true;
        }
        return openPlayer(source.player);
    }

    function openPlayer(player) {
        const pid = Sources.pidOf(player.dbusName);
        // The island's own engine, on a page that is not YouTube Music's.
        if (pid === Quickshell.processId)
            return false;
        if (pid > 0) {
            sourceWindow.raise(pid, player.trackTitle);
            return true;
        }
        if (Windows.focusApp([player.desktopEntry, player.identity]))
            return true;
        if (player.canRaise)
            player.raise();
        return player.canRaise;
    }

    Connections {
        target: BrowserTabs

        function onFocused(pid, title) {
            if (!answer.running || answer.tab.pid !== pid)
                return;
            answer.stop();
            sourceWindow.raise(pid, title);
        }
    }

    // The extension did not answer: the browser's window is still a start.
    Timer {
        id: answer

        property var tab: null

        interval: 600
        onTriggered: sourceWindow.raise(tab.pid, tab.title)
    }

    SourceWindow {
        id: sourceWindow
    }
}
