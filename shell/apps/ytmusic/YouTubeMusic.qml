pragma Singleton

// YouTube Music service: music.youtube.com as the island's web app, its links, the song it names and saved state.

import QtQuick
import Quickshell
import qs.apps.web
import qs.services.state

// YouTube Music for the island: its web app, one page shared by every
// monitor (see WebApp for the page, its profile and what surrounds it).
// Its links are YouTubeMusicLinks'.
//
// The injected style rebuilds the page in the island's look, close to
// Isla's own Spotify, and the script keeps it to music: no video ever
// shows. Their partials are under web/, in the order below. The page
// plays through the engine's own MPRIS player (identity "quickshell"),
// which Media reads like any other; `song` tells it that player is this
// page.
WebApp {
    id: root

    appId: "ytmusic"
    appName: "YouTube Music"
    // ISLA_YTMUSIC_URL loads another page in the same view, e.g. a local
    // file to try link handling without YouTube Music.
    home: Quickshell.env("ISLA_YTMUSIC_URL") || "https://music.youtube.com/"
    running: IslaState.ytmusicRunning
    screen: IslaState.ytmusicScreen
    // In cascade order: the palette and YouTube's shared colors, the
    // controls, the frame, browsing, the player bar, the now playing
    // page, menus, then Demo mode's blur last.
    styles: restyled ? ["css/palette/root.css", "css/palette/tokens.css", "css/palette/text.css", "css/system.css", "css/controls.css", "css/frame/bars.css", "css/frame/guide.css", "css/browse/shelves.css", "css/browse/rows.css", "css/browse/chips-and-headers.css", "css/player-bar/track.css", "css/player-bar/transport.css", "css/player-bar/scrubber-and-actions.css", "css/now-playing/stage.css", "css/now-playing/side-panel.css", "css/menus.css", "css/demo.css"] : ["css/demo.css"]
    // The store first: audio-only, the cover, its media artwork and the
    // tabs read it.
    // In the site's own look, only what the island needs.
    scripts: restyled ? ["js/core.js", "/apps/web/js/zoom.js", "/apps/web/js/scrollbars.js", "js/no-leave-prompt.js", "js/store.js", "js/audio-only.js", "js/cover.js", "js/media-art.js", "js/tabs.js", "js/start.js"] : ["js/core.js", "/apps/web/js/zoom.js", "js/no-leave-prompt.js", "js/store.js", "js/cover.js", "js/media-art.js", "js/start.js"]
    zoom: IslaState.ytmusicZoom
    popupTitle: "YouTube Music window"
    popupSize: Qt.size(520, 680)
    // Its windows follow the same links, Google's sign-in blocked too.
    popupGuardsLinks: true

    // The song the page is on, from its title ("<song> | YouTube Music"
    // while one is loaded, "YouTube Music" otherwise); "" when none.
    property string song: ""

    onPageTitle: title => song = YouTubeMusicLinks.songOf(title)
    onStopped: song = ""
    onOpenRequested: IslaState.openWebApp("ytmusic")
    onCloseRequested: IslaState.closeWebApp("ytmusic")

    // YouTube's own sign-in and consent pages stay in the view; every
    // other host leaves for the browser.
    function leavesOnClick(url) {
        return /^https?:/i.test(url) && WebPage.hostOf(url) !== homeHost && !YouTubeMusicLinks.isSignIn(url);
    }

    // Google's account sign-in never loads here, so the saved profile only
    // ever holds youtube.com's session, never the whole Google account's.
    // The sign-in is YouTube's cookies brought in from a browser.
    function blocksNavigation(url) {
        return YouTubeMusicLinks.isGoogleAccount(url);
    }

    // Whether `player` (an MPRIS player) is this page: the island's own
    // engine's player while the page sounds or names the song it plays.
    // The engine has one player for every page, the other web apps' too.
    function owns(player) {
        return view !== null && player.identity === Qt.application.name && (view.recentlyAudible || (song !== "" && player.trackTitle === song));
    }

    // Opens a link (see YouTubeMusicLinks.webUrlOf) in the view, shown on
    // the focused monitor. False, with nothing opened, for a link it has
    // no page for.
    function openUrl(link) {
        const target = YouTubeMusicLinks.webUrlOf(link);
        if (target === null)
            return false;
        if (target !== "") {
            if (view !== null)
                view.url = target;
            else
                startUrl = target;
        }
        IslaState.openWebApp("ytmusic");
        return true;
    }
}
